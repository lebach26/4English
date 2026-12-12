"""Xuất dữ liệu.

- `full`: mọi nguồn đã nhập — chỉ dùng nội bộ / đánh giá.
- `distributable`: CHỈ nguồn `distributable: yes`. Đây là bản dùng được cho
  ứng dụng. Nguồn `unresolved` (FVDP, en_UK) bị loại hẳn.

Mỗi lần xuất ghi: `lexicon.sqlite`, `jsonl/*.jsonl`, `entries.csv`,
`LICENSES.json` + `ATTRIBUTION.md`, `rejected.csv`, `quality_report.{json,md}`,
`build_manifest.json`.
"""

from __future__ import annotations

import csv
import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from . import __version__
from .reporting import full_report, to_markdown
from .storage import SCHEMA

TABLES_BY_SOURCE = {
    "senses": "source",
    "translations": "source",
    "examples": "source",
    "relations": "source",
    "pronunciations": "source",
    "sentence_pairs": "source",
    "entry_sources": "source",
}


def _allowed_sources(conn: sqlite3.Connection, profile: str) -> list[str]:
    if profile == "full":
        return [r[0] for r in conn.execute("SELECT key FROM sources")]
    return [r[0] for r in conn.execute("SELECT key FROM sources WHERE distributable='yes'")]


def export(canonical: Path, out_dir: Path, profile: str = "distributable") -> dict[str, Any]:
    if profile not in {"full", "distributable"}:
        raise ValueError(profile)
    out_dir.mkdir(parents=True, exist_ok=True)
    target = out_dir / "lexicon.sqlite"
    if target.exists():
        target.unlink()

    src = sqlite3.connect(canonical)
    allowed = _allowed_sources(src, profile)
    src.close()

    dst = sqlite3.connect(target, isolation_level=None)
    dst.executescript(SCHEMA)
    dst.execute("ATTACH DATABASE ? AS c", (str(canonical),))
    marks = ",".join("?" * len(allowed)) or "''"
    dst.execute("BEGIN")
    dst.execute(f"INSERT INTO sources SELECT * FROM c.sources WHERE key IN ({marks})", allowed)
    # Mục từ trước (khóa ngoại): chỉ mục từ có ít nhất một nguồn được phép.
    dst.execute(
        "INSERT INTO entries SELECT * FROM c.entries WHERE entry_id IN "
        f"(SELECT entry_id FROM c.entry_sources WHERE source IN ({marks}))",
        allowed,
    )
    for table, col in TABLES_BY_SOURCE.items():
        dst.execute(f"INSERT INTO {table} SELECT * FROM c.{table} WHERE {col} IN ({marks})", allowed)
    for table in ("issues", "rejected"):
        dst.execute(f"INSERT INTO {table} SELECT * FROM c.{table} WHERE source IN ({marks})", allowed)
    dst.execute(f"INSERT INTO imports SELECT * FROM c.imports WHERE source IN ({marks})", allowed)
    dst.execute("COMMIT")
    dst.execute("DETACH DATABASE c")
    dst.execute("VACUUM")

    _jsonl(dst, out_dir / "jsonl")
    _entries_csv(dst, out_dir / "entries.csv")
    _rejected_csv(dst, out_dir / "rejected.csv")
    licenses = _licenses(dst, out_dir)
    report = full_report(dst)
    (out_dir / "quality_report.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    (out_dir / "quality_report.md").write_text(to_markdown(report), encoding="utf-8")
    manifest = {
        "tool": "gaplai-lexicon",
        "version": __version__,
        "profile": profile,
        "built_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "sources": licenses,
        "imports": report["quality"]["imports"],
        "counts": {k: v for k, v in report["coverage"].items() if not isinstance(v, (dict, str))},
    }
    (out_dir / "build_manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    dst.close()
    return manifest


def _jsonl(conn: sqlite3.Connection, folder: Path) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    for table in ("entries", "entry_sources", "senses", "translations", "examples", "relations",
                  "pronunciations", "sentence_pairs"):
        cur = conn.execute(f"SELECT * FROM {table}")
        cols = [d[0] for d in cur.description]
        with (folder / f"{table}.jsonl").open("w", encoding="utf-8", newline="\n") as f:
            for row in cur:
                f.write(json.dumps(dict(zip(cols, row)), ensure_ascii=False) + "\n")


def _entries_csv(conn: sqlite3.Connection, path: Path) -> None:
    """Một dòng mỗi mục từ để xem nhanh (không thay cho dữ liệu đầy đủ)."""
    cur = conn.execute(
        """
        SELECT e.lemma,
          (SELECT GROUP_CONCAT(DISTINCT pos) FROM senses s WHERE s.entry_id=e.entry_id AND pos<>''),
          (SELECT COUNT(*) FROM senses s WHERE s.entry_id=e.entry_id),
          (SELECT t.text FROM senses s JOIN translations t ON t.sense_id=s.sense_id
             WHERE s.entry_id=e.entry_id ORDER BY s.source, s.sense_order LIMIT 1),
          (SELECT definition FROM senses s WHERE s.entry_id=e.entry_id AND definition_lang='en'
             ORDER BY s.sense_order LIMIT 1),
          (SELECT ipa FROM pronunciations p WHERE p.entry_id=e.entry_id ORDER BY variety LIMIT 1),
          (SELECT GROUP_CONCAT(DISTINCT source) FROM entry_sources x WHERE x.entry_id=e.entry_id)
        FROM entries e ORDER BY e.normalized_lemma
        """
    )
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow(["lemma", "pos", "senses", "first_vi", "first_en_definition", "ipa", "sources"])
        w.writerows(cur)


def _rejected_csv(conn: sqlite3.Connection, path: Path) -> None:
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow(["record_type", "record_id", "source", "rules", "payload_json"])
        w.writerows(conn.execute("SELECT * FROM rejected ORDER BY source, record_type"))


def _licenses(conn: sqlite3.Connection, out_dir: Path) -> list[dict[str, Any]]:
    rows = [
        {"key": k, "name": n, "url": u, "distributable": d, "license": json.loads(lj), "last_verified": lv}
        for k, n, u, d, lj, lv in conn.execute(
            "SELECT key, name, url, distributable, license_json, last_verified FROM sources ORDER BY key"
        )
    ]
    (out_dir / "LICENSES.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2), encoding="utf-8")
    md = ["# Ghi nguồn và giấy phép", ""]
    for r in rows:
        lic = r["license"]
        md += [
            f"## {r['name']}",
            "",
            f"- Nguồn: {r['url']}",
            f"- Giấy phép: {lic.get('id')} ({lic.get('url', '')})",
            f"- Chia sẻ tương tự: {lic.get('share_alike')}",
            f"- Ghi nguồn: {lic.get('attribution', '').strip()}",
            "",
        ]
    (out_dir / "ATTRIBUTION.md").write_text("\n".join(md), encoding="utf-8")
    return rows
