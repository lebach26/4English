"""Kho chuẩn SQLite, kiểm tra + chống trùng + điểm dừng khi nhập.

- Mỗi nguồn nhập trong MỘT giao dịch. Bị ngắt giữa chừng → giao dịch hủy, kho
  không có dữ liệu nửa vời; lần chạy sau nhập lại nguồn đó.
- Bảng `imports` là điểm dừng: nguồn đã nhập xong với đúng bộ mã băm tệp thô
  sẽ được bỏ qua (chạy lại không làm gì) trừ khi `force=True`.
- Định danh ổn định + `INSERT OR IGNORE` → nhập lại cùng dữ liệu không tạo bản
  sao.
- Bản ghi `review` vẫn được nhập (cờ `status='review'`) và có dòng trong
  `issues`; bản ghi `rejected` KHÔNG vào bảng chính, chỉ ghi vào `rejected`.
"""

from __future__ import annotations

import json
import sqlite3
from collections import Counter
from contextlib import closing
from dataclasses import asdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterable, Iterator

from . import validation as v
from .model import Batch
from .normalization import normalize_lemma
from .registry import Source

SCHEMA = """
PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS sources (
  key TEXT PRIMARY KEY, name TEXT, url TEXT, category TEXT, tier INTEGER,
  distributable TEXT, quality_label TEXT, license_json TEXT, last_verified TEXT
);
CREATE TABLE IF NOT EXISTS entries (
  entry_id TEXT PRIMARY KEY, language TEXT NOT NULL, lemma TEXT NOT NULL,
  normalized_lemma TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_entries_lookup ON entries(language, normalized_lemma);
CREATE TABLE IF NOT EXISTS entry_sources (
  entry_id TEXT NOT NULL REFERENCES entries(entry_id), source TEXT NOT NULL,
  source_ref TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'accepted',
  PRIMARY KEY (entry_id, source, source_ref)
);
CREATE INDEX IF NOT EXISTS idx_entry_sources_source ON entry_sources(source);
CREATE TABLE IF NOT EXISTS senses (
  sense_id TEXT PRIMARY KEY, entry_id TEXT NOT NULL REFERENCES entries(entry_id),
  source TEXT NOT NULL, source_ref TEXT, sense_order INTEGER, pos TEXT,
  definition TEXT, definition_lang TEXT, labels_json TEXT,
  quality TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'accepted'
);
CREATE INDEX IF NOT EXISTS idx_senses_entry ON senses(entry_id, source, sense_order);
CREATE TABLE IF NOT EXISTS translations (
  translation_id TEXT PRIMARY KEY, sense_id TEXT NOT NULL REFERENCES senses(sense_id),
  target_lang TEXT NOT NULL, text TEXT NOT NULL, kind TEXT, note TEXT,
  source TEXT NOT NULL, quality TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'accepted'
);
CREATE INDEX IF NOT EXISTS idx_translations_sense ON translations(sense_id);
CREATE TABLE IF NOT EXISTS examples (
  example_id TEXT PRIMARY KEY, owner_id TEXT NOT NULL, text TEXT NOT NULL,
  text_lang TEXT, translation TEXT, translation_lang TEXT, source TEXT NOT NULL,
  source_ref TEXT, quality TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'accepted'
);
CREATE INDEX IF NOT EXISTS idx_examples_owner ON examples(owner_id);
CREATE TABLE IF NOT EXISTS relations (
  relation_id TEXT PRIMARY KEY, from_id TEXT NOT NULL, kind TEXT NOT NULL,
  target TEXT NOT NULL, source TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_relations_from ON relations(from_id, kind);
CREATE TABLE IF NOT EXISTS pronunciations (
  pron_id TEXT PRIMARY KEY, entry_id TEXT NOT NULL REFERENCES entries(entry_id),
  ipa TEXT NOT NULL, variety TEXT, source TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_pron_entry ON pronunciations(entry_id);
CREATE TABLE IF NOT EXISTS sentence_pairs (
  pair_id TEXT PRIMARY KEY, source TEXT NOT NULL, en TEXT NOT NULL, vi TEXT NOT NULL,
  en_ref TEXT, vi_ref TEXT, dedup_key TEXT NOT NULL, quality TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'accepted'
);
CREATE INDEX IF NOT EXISTS idx_pairs_dedup ON sentence_pairs(source, dedup_key);
CREATE TABLE IF NOT EXISTS issues (
  record_type TEXT, record_id TEXT, source TEXT, severity TEXT, rule TEXT, detail TEXT,
  PRIMARY KEY (record_type, record_id, rule)
);
CREATE TABLE IF NOT EXISTS rejected (
  record_type TEXT, record_id TEXT, source TEXT, rules TEXT, payload_json TEXT,
  PRIMARY KEY (record_type, record_id)
);
CREATE TABLE IF NOT EXISTS imports (
  source TEXT PRIMARY KEY, raw_sha256 TEXT NOT NULL, status TEXT NOT NULL,
  started_at TEXT, finished_at TEXT, stats_json TEXT, transformations TEXT
);
"""

TRANSFORMATIONS = (
    "NFC; gom khoảng trắng; chuẩn dấu nháy/gạch nối; khóa tra chữ thường; "
    "tách nhãn đầu nghĩa (FVDP); thành ngữ FVDP thành mục riêng"
)


def connect(db_path: Path) -> sqlite3.Connection:
    db_path.parent.mkdir(parents=True, exist_ok=True)
    # Tự quản lý giao dịch (BEGIN/COMMIT tường minh trong import_source).
    conn = sqlite3.connect(db_path, isolation_level=None)
    conn.executescript(SCHEMA)
    return conn


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def raw_fingerprint(checksums: Iterable[str]) -> str:
    return ",".join(sorted(checksums))


def already_imported(conn: sqlite3.Connection, source: str, fingerprint: str) -> bool:
    row = conn.execute("SELECT raw_sha256, status FROM imports WHERE source=?", (source,)).fetchone()
    return bool(row and row[0] == fingerprint and row[1] == "done")


def _purge(conn: sqlite3.Connection, source: str) -> None:
    """Xóa dữ liệu cũ của nguồn trước khi nhập lại (bản thô đã đổi hoặc --force)."""
    conn.execute(
        "DELETE FROM translations WHERE source=?", (source,)
    )
    conn.execute("DELETE FROM examples WHERE source=?", (source,))
    conn.execute("DELETE FROM relations WHERE source=?", (source,))
    conn.execute("DELETE FROM pronunciations WHERE source=?", (source,))
    conn.execute("DELETE FROM senses WHERE source=?", (source,))
    conn.execute("DELETE FROM sentence_pairs WHERE source=?", (source,))
    conn.execute("DELETE FROM entry_sources WHERE source=?", (source,))
    conn.execute("DELETE FROM issues WHERE source=?", (source,))
    conn.execute("DELETE FROM rejected WHERE source=?", (source,))
    conn.execute(
        "DELETE FROM entries WHERE entry_id NOT IN (SELECT entry_id FROM entry_sources)"
    )


def register_sources(conn: sqlite3.Connection, sources: Iterable[Source]) -> None:
    for s in sources:
        conn.execute(
            "INSERT OR REPLACE INTO sources VALUES (?,?,?,?,?,?,?,?,?)",
            (s.key, s.name, s.url, s.category, s.tier, s.distributable, s.quality_label,
             json.dumps(s.license, ensure_ascii=False), s.last_verified),
        )
    conn.commit()


def pair_dedup_key(en: str, vi: str) -> str:
    def norm(s: str) -> str:
        return " ".join("".join(ch for ch in normalize_lemma(s) if ch.isalnum() or ch.isspace()).split())

    return f"{norm(en)}|{norm(vi)}"


class Importer:
    def __init__(self, conn: sqlite3.Connection, source: Source, rules: v.Rules = v.DEFAULT_RULES):
        self.conn = conn
        self.source = source
        self.rules = rules
        self.stats: Counter[str] = Counter()
        self._sense_keys: set[tuple[str, str, str]] = set()
        self._pair_keys: set[str] = set()
        self._headwords: dict[str, str] = {}

    # -------------------------------------------------------------- helpers
    def _issues(self, rtype: str, rid: str, issues: list) -> str:
        status = v.worst(issues)
        for i in issues:
            self.conn.execute(
                "INSERT OR IGNORE INTO issues VALUES (?,?,?,?,?,?)",
                (rtype, rid, self.source.key, i.severity, i.rule, i.detail),
            )
            self.stats[f"issue.{rtype}.{i.rule}"] += 1
        self.stats[f"{rtype}.{status}"] += 1
        return status

    def _reject(self, rtype: str, rid: str, issues: list, obj: object) -> None:
        self.conn.execute(
            "INSERT OR IGNORE INTO rejected VALUES (?,?,?,?,?)",
            (rtype, rid, self.source.key, ",".join(i.rule for i in issues),
             json.dumps(asdict(obj), ensure_ascii=False)),  # type: ignore[arg-type]
        )

    def _insert(self, sql: str, params: tuple, counter: str) -> None:
        cur = self.conn.execute(sql, params)
        self.stats[counter if cur.rowcount else f"duplicate.{counter}"] += 1

    # ----------------------------------------------------------------- batch
    def add(self, b: Batch) -> None:
        q = self.source.quality_label
        ok_entries: set[str] = set()
        for e in b.entries:
            issues = v.check_entry(e, self.rules)
            status = self._issues("entry", e.entry_id, issues)
            if status == "rejected":
                self._reject("entry", e.entry_id, issues, e)
                continue
            ok_entries.add(e.entry_id)
            self._headwords[e.entry_id] = e.lemma
            cur = self.conn.execute(
                "INSERT OR IGNORE INTO entries VALUES (?,?,?,?)",
                (e.entry_id, e.language, e.lemma, e.normalized_lemma),
            )
            self.stats["entries.new" if cur.rowcount else "entries.existing"] += 1
            self._insert(
                "INSERT OR IGNORE INTO entry_sources VALUES (?,?,?,?)",
                (e.entry_id, self.source.key, e.source_ref, status),
                "entry_sources",
            )

        ok_senses: set[str] = set()
        for s in b.senses:
            if s.entry_id not in ok_entries:
                self.stats["sense.orphan"] += 1
                continue
            issues = v.check_sense(s, self.rules)
            status = self._issues("sense", s.sense_id, issues)
            if status == "rejected":
                self._reject("sense", s.sense_id, issues, s)
                continue
            # Trùng nghĩa CÙNG NGUỒN: cùng mục, cùng từ loại, cùng nội dung. Không
            # bao giờ gộp nghĩa giữa các nguồn.
            gloss = s.definition or "|".join(
                sorted(t.text for t in b.translations if t.sense_id == s.sense_id)
            )
            key = (s.entry_id, s.pos, normalize_lemma(gloss))
            if gloss and key in self._sense_keys:
                self.stats["duplicate.sense_same_source"] += 1
                continue
            self._sense_keys.add(key)
            ok_senses.add(s.sense_id)
            label = "review" if status == "review" else q
            self._insert(
                "INSERT OR IGNORE INTO senses VALUES (?,?,?,?,?,?,?,?,?,?,?)",
                (s.sense_id, s.entry_id, s.source, s.source_ref, s.order, s.pos, s.definition,
                 s.definition_lang, json.dumps(list(s.labels), ensure_ascii=False), label, status),
                "senses",
            )

        sense_entry = {s.sense_id: s.entry_id for s in b.senses}
        for t in b.translations:
            if t.sense_id not in ok_senses:
                continue
            head = self._headwords.get(sense_entry.get(t.sense_id, ""), "")
            issues = v.check_translation(t, head, self.rules)
            status = self._issues("translation", t.translation_id, issues)
            if status == "rejected":
                self._reject("translation", t.translation_id, issues, t)
                continue
            self._insert(
                "INSERT OR IGNORE INTO translations VALUES (?,?,?,?,?,?,?,?,?)",
                (t.translation_id, t.sense_id, t.target_lang, t.text, t.kind, t.note, t.source,
                 "review" if status == "review" else q, status),
                "translations",
            )

        owners = ok_senses | ok_entries
        for x in b.examples:
            if x.owner_id not in owners:
                continue
            issues = v.check_example(x, self.rules)
            status = self._issues("example", x.example_id, issues)
            if status == "rejected":
                self._reject("example", x.example_id, issues, x)
                continue
            self._insert(
                "INSERT OR IGNORE INTO examples VALUES (?,?,?,?,?,?,?,?,?,?)",
                (x.example_id, x.owner_id, x.text, x.text_lang, x.translation, x.translation_lang,
                 x.source, x.source_ref, "review" if status == "review" else q, status),
                "examples",
            )

        for r in b.relations:
            if r.from_id in owners and r.target.strip():
                self._insert(
                    "INSERT OR IGNORE INTO relations VALUES (?,?,?,?,?)",
                    (r.relation_id, r.from_id, r.kind, r.target, r.source),
                    f"relations.{r.kind}",
                )

        for p in b.pronunciations:
            if p.entry_id in ok_entries and p.ipa.strip():
                self._insert(
                    "INSERT OR IGNORE INTO pronunciations VALUES (?,?,?,?,?)",
                    (p.pron_id, p.entry_id, p.ipa, p.variety, p.source),
                    "pronunciations",
                )

        for p in b.pairs:
            issues = v.check_pair(p, self.rules)
            status = self._issues("pair", p.pair_id, issues)
            if status == "rejected":
                self._reject("pair", p.pair_id, issues, p)
                continue
            key = pair_dedup_key(p.en, p.vi)
            if key in self._pair_keys:
                # Trùng gần (khác dấu câu/hoa thường) với cặp đã có: giữ cặp đầu.
                self.stats["duplicate.pair_near"] += 1
                continue
            self._pair_keys.add(key)
            self._insert(
                "INSERT OR IGNORE INTO sentence_pairs VALUES (?,?,?,?,?,?,?,?,?)",
                (p.pair_id, p.source, p.en, p.vi, p.en_ref, p.vi_ref, key,
                 "review" if status == "review" else q, status),
                "sentence_pairs",
            )


def import_source(
    conn: sqlite3.Connection,
    source: Source,
    batches: Iterator[Batch],
    fingerprint: str,
    *,
    rules: v.Rules = v.DEFAULT_RULES,
) -> Counter[str]:
    """Nhập một nguồn trong một giao dịch; ghi điểm dừng khi xong."""
    importer = Importer(conn, source, rules)
    started = _now()
    try:
        conn.execute("BEGIN")
        _purge(conn, source.key)
        for batch in batches:
            importer.add(batch)
        conn.execute(
            "INSERT OR REPLACE INTO imports VALUES (?,?,?,?,?,?,?)",
            (source.key, fingerprint, "done", started, _now(),
             json.dumps(dict(importer.stats), ensure_ascii=False), TRANSFORMATIONS),
        )
        conn.execute("COMMIT")
    except BaseException:
        conn.execute("ROLLBACK")
        raise
    return importer.stats


def table_counts(conn: sqlite3.Connection) -> dict[str, int]:
    out = {}
    with closing(conn.cursor()) as cur:
        for t in ("entries", "senses", "translations", "examples", "relations",
                  "pronunciations", "sentence_pairs", "issues", "rejected"):
            out[t] = cur.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0]
    return out
