"""Kiểm thử tích hợp: nhập kho, chống trùng, giữ nghĩa, điểm dừng, xuất."""

from __future__ import annotations

import io
import json
import sqlite3
import urllib.error
from pathlib import Path

import pytest

from lexicon import export as exporter
from lexicon import storage
from lexicon.ingestion import Downloader, FetchError, latest_files, sha256_of
from lexicon.registry import SourceFile
from lexicon.sources import PARSERS

from .conftest import make_source


def _build(tmp_path: Path, fixtures, sources, keys=("oewn", "fvdp", "tatoeba_en_vi", "ipadict_en_us")):
    conn = storage.connect(tmp_path / "lex.sqlite")
    storage.register_sources(conn, sources.values())
    for k in keys:
        files = fixtures[k]
        fp = storage.raw_fingerprint(sha256_of(p) for p in files.values())
        storage.import_source(conn, sources[k], PARSERS[k](files, k), fp)
    return conn


def test_senses_from_different_sources_are_never_merged(tmp_path, fixtures, sources):
    conn = _build(tmp_path, fixtures, sources)
    bank = conn.execute("SELECT entry_id FROM entries WHERE normalized_lemma='bank'").fetchall()
    assert len(bank) == 1  # một mục từ dùng chung
    by_source = dict(conn.execute(
        "SELECT source, COUNT(*) FROM senses WHERE entry_id=? GROUP BY source", (bank[0][0],)
    ).fetchall())
    # FVDP: "bờ" (một lần — bản trùng cùng nguồn bị bỏ), "đắp bờ", "nhà ngân hàng".
    assert by_source == {"oewn": 2, "fvdp": 3}
    srcs = {r[0] for r in conn.execute("SELECT source FROM entry_sources WHERE entry_id=?", (bank[0][0],))}
    assert srcs == {"oewn", "fvdp", "ipadict_en_us"}


def test_quality_labels_review_and_reject(tmp_path, fixtures, sources):
    conn = _build(tmp_path, fixtures, sources)
    # "okay" → "okay": nghi ngờ, vào hàng xem xét nhưng VẪN nhập.
    row = conn.execute(
        "SELECT t.status, t.quality FROM translations t WHERE t.text='okay'"
    ).fetchone()
    assert row == ("review", "review")
    # Nghĩa hỏng mã hóa bị loại, có trong bảng rejected, không có trong translations.
    assert conn.execute("SELECT COUNT(*) FROM translations WHERE text LIKE 'Ã%'").fetchone()[0] == 0
    assert conn.execute("SELECT COUNT(*) FROM rejected WHERE rules LIKE '%mojibake%'").fetchone()[0] == 1
    # Cặp câu giống hệt nhau bị loại; cặp trùng gần (khác dấu câu) bị bỏ.
    pairs = conn.execute("SELECT en FROM sentence_pairs").fetchall()
    assert ("Hello",) not in pairs
    assert len(pairs) == 3
    stats = json.loads(conn.execute("SELECT stats_json FROM imports WHERE source='tatoeba_en_vi'").fetchone()[0])
    assert stats["duplicate.pair_near"] == 1
    q = dict(conn.execute("SELECT source, quality FROM senses GROUP BY source").fetchall())
    assert q["oewn"] == "source_editorial"


def test_idempotent_rerun_and_checkpoint(tmp_path, fixtures, sources):
    conn = _build(tmp_path, fixtures, sources)
    before = storage.table_counts(conn)
    fp = storage.raw_fingerprint(sha256_of(p) for p in fixtures["fvdp"].values())
    assert storage.already_imported(conn, "fvdp", fp)
    # Nhập lại cưỡng bức: cùng kết quả, không nhân bản.
    storage.import_source(conn, sources["fvdp"], PARSERS["fvdp"](fixtures["fvdp"], "fvdp"), fp)
    assert storage.table_counts(conn) == before


def test_interrupted_import_rolls_back(tmp_path, fixtures, sources):
    conn = _build(tmp_path, fixtures, sources, keys=("oewn",))
    before = storage.table_counts(conn)

    def broken():
        yield from PARSERS["fvdp"](fixtures["fvdp"], "fvdp")
        raise KeyboardInterrupt  # bị ngắt sau khi đã đọc

    with pytest.raises(KeyboardInterrupt):
        storage.import_source(conn, sources["fvdp"], broken(), "fp")
    assert storage.table_counts(conn) == before
    assert conn.execute("SELECT COUNT(*) FROM imports WHERE source='fvdp'").fetchone()[0] == 0
    # Chạy lại hoàn tất bình thường.
    storage.import_source(conn, sources["fvdp"], PARSERS["fvdp"](fixtures["fvdp"], "fvdp"), "fp")
    assert storage.already_imported(conn, "fvdp", "fp")


def test_distributable_export_excludes_unresolved_and_is_consistent(tmp_path, fixtures, sources):
    conn = _build(tmp_path, fixtures, sources)
    conn.close()
    out = tmp_path / "export"
    manifest = exporter.export(tmp_path / "lex.sqlite", out, "distributable")
    db = sqlite3.connect(out / "lexicon.sqlite")
    assert db.execute("SELECT COUNT(*) FROM senses WHERE source='fvdp'").fetchone()[0] == 0
    assert db.execute("SELECT COUNT(*) FROM sources WHERE key='fvdp'").fetchone()[0] == 0
    # Thành ngữ chỉ có ở FVDP → không còn mục từ đó.
    assert db.execute("SELECT COUNT(*) FROM entries WHERE lemma='to bank on'").fetchone()[0] == 0
    # JSONL khớp SQLite.
    for table in ("entries", "senses", "translations", "examples", "sentence_pairs"):
        n = db.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        lines = (out / "jsonl" / f"{table}.jsonl").read_text(encoding="utf-8").splitlines()
        assert len(lines) == n, table
    assert {s["key"] for s in manifest["sources"]} == {"oewn", "tatoeba_en_vi", "ipadict_en_us"}
    assert "Ghi nguồn" in (out / "ATTRIBUTION.md").read_text(encoding="utf-8")
    full = exporter.export(tmp_path / "lex.sqlite", tmp_path / "full", "full")
    assert "fvdp" in {s["key"] for s in full["sources"]}


# ------------------------------------------------------------ bộ tải
class _Resp:
    def __init__(self, data: bytes, status: int = 200):
        self._b = io.BytesIO(data)
        self.status = status

    def read(self, n: int = -1) -> bytes:
        return self._b.read(n)


def test_downloader_retries_resumes_and_never_duplicates(tmp_path):
    calls: list[str | None] = []
    payload = b"0123456789"

    def opener(req, timeout):
        rng = req.get_header("Range")
        calls.append(rng)
        if len(calls) == 1:
            raise urllib.error.URLError("mạng chập chờn")
        if rng:
            start = int(rng.split("=")[1].rstrip("-"))
            return _Resp(payload[start:], 206)
        return _Resp(payload)

    src = make_source("demo")
    from dataclasses import replace
    src = replace(src, files=(SourceFile(name="f.txt", url="https://example.org/f.txt"),))
    dl = Downloader(tmp_path, retries=3, base_delay=0, min_interval=0, opener=opener, sleep=lambda s: None)
    # Giả lập một lần tải dở trước đó.
    part = tmp_path / "demo" / ".partial" / "f.txt.part"
    part.parent.mkdir(parents=True)
    part.write_bytes(payload[:4])

    [got] = dl.fetch(src)
    assert got.path.read_bytes() == payload
    assert calls[1] == "bytes=4-"  # tải tiếp từ byte thứ 4
    # Lần sau: cùng nội dung → cùng chỗ, manifest không thêm dòng.
    dl.fetch(src)
    manifest = json.loads((tmp_path / "demo" / "manifest.json").read_text(encoding="utf-8"))
    assert len(manifest) == 1
    assert latest_files(tmp_path, "demo")["f.txt"].sha256 == got.sha256


def test_downloader_gives_up_on_404(tmp_path):
    def opener(req, timeout):
        raise urllib.error.HTTPError(req.full_url, 404, "Not Found", {}, None)

    from dataclasses import replace
    src = replace(make_source("demo"), files=(SourceFile(name="f", url="https://example.org/f"),))
    dl = Downloader(tmp_path, opener=opener, sleep=lambda s: None, min_interval=0)
    with pytest.raises(FetchError, match="404"):
        dl.fetch(src)


def test_dry_run_does_not_download(tmp_path):
    def opener(req, timeout):  # pragma: no cover
        raise AssertionError("không được gọi mạng")

    dl = Downloader(tmp_path, opener=opener)
    assert dl.fetch(make_source("demo"), dry_run=True) == []
