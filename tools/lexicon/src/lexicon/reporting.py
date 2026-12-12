"""Báo cáo độ phủ, chồng lấn nguồn, chất lượng — từ chính kho SQLite."""

from __future__ import annotations

import json
import sqlite3
from typing import Any


def _one(conn: sqlite3.Connection, sql: str, *args: Any) -> int:
    return int(conn.execute(sql, args).fetchone()[0] or 0)


def coverage(conn: sqlite3.Connection) -> dict[str, Any]:
    r: dict[str, Any] = {}
    r["headwords_en"] = _one(conn, "SELECT COUNT(*) FROM entries WHERE language='en'")
    r["headwords_multiword"] = _one(
        conn, "SELECT COUNT(*) FROM entries WHERE language='en' AND lemma LIKE '% %'"
    )
    r["senses"] = _one(conn, "SELECT COUNT(*) FROM senses")
    r["senses_with_en_definition"] = _one(
        conn, "SELECT COUNT(*) FROM senses WHERE definition IS NOT NULL AND definition_lang='en'"
    )
    r["en_vi_translations"] = _one(conn, "SELECT COUNT(*) FROM translations WHERE target_lang='vi'")
    r["headwords_with_vi"] = _one(
        conn,
        "SELECT COUNT(DISTINCT s.entry_id) FROM senses s JOIN translations t ON t.sense_id=s.sense_id"
        " WHERE t.target_lang='vi'",
    )
    r["headwords_with_en_definition"] = _one(
        conn, "SELECT COUNT(DISTINCT entry_id) FROM senses WHERE definition_lang='en'"
    )
    r["headwords_with_ipa"] = _one(conn, "SELECT COUNT(DISTINCT entry_id) FROM pronunciations")
    r["headwords_with_vi_and_en_definition"] = _one(
        conn,
        "SELECT COUNT(*) FROM (SELECT s.entry_id FROM senses s JOIN translations t"
        " ON t.sense_id=s.sense_id WHERE t.target_lang='vi' INTERSECT"
        " SELECT entry_id FROM senses WHERE definition_lang='en')",
    )
    r["phrases_idioms"] = _one(conn, "SELECT COUNT(*) FROM senses WHERE pos='phrase'")
    r["examples"] = _one(conn, "SELECT COUNT(*) FROM examples")
    r["examples_with_vi"] = _one(
        conn, "SELECT COUNT(*) FROM examples WHERE translation IS NOT NULL AND translation_lang='vi'"
    )
    r["sentence_pairs"] = _one(conn, "SELECT COUNT(*) FROM sentence_pairs")
    r["pos"] = dict(conn.execute(
        "SELECT COALESCE(NULLIF(pos,''),'(trống)'), COUNT(*) FROM senses GROUP BY 1 ORDER BY 2 DESC"
    ).fetchall())
    r["relations"] = dict(conn.execute("SELECT kind, COUNT(*) FROM relations GROUP BY kind").fetchall())
    r["cefr"] = "chưa có nguồn CEFR được phép phân phối"
    r["frequency"] = "chưa nhập"
    return r


def source_contribution(conn: sqlite3.Connection) -> list[dict[str, Any]]:
    rows = []
    sources = [r[0] for r in conn.execute("SELECT key FROM sources ORDER BY key")]
    for s in sources:
        headwords = _one(conn, "SELECT COUNT(DISTINCT entry_id) FROM entry_sources WHERE source=?", s)
        if not headwords and not _one(conn, "SELECT COUNT(*) FROM sentence_pairs WHERE source=?", s):
            continue
        unique = _one(
            conn,
            "SELECT COUNT(*) FROM (SELECT DISTINCT entry_id FROM entry_sources WHERE source=?"
            " EXCEPT SELECT entry_id FROM entry_sources WHERE source<>?)",
            s, s,
        )
        rows.append({
            "source": s,
            "distributable": conn.execute("SELECT distributable FROM sources WHERE key=?", (s,)).fetchone()[0],
            "headwords": headwords,
            "headwords_only_here": unique,
            "senses": _one(conn, "SELECT COUNT(*) FROM senses WHERE source=?", s),
            "translations": _one(conn, "SELECT COUNT(*) FROM translations WHERE source=?", s),
            "examples": _one(conn, "SELECT COUNT(*) FROM examples WHERE source=?", s),
            "pronunciations": _one(conn, "SELECT COUNT(*) FROM pronunciations WHERE source=?", s),
            "sentence_pairs": _one(conn, "SELECT COUNT(*) FROM sentence_pairs WHERE source=?", s),
            "review": _one(conn, "SELECT COUNT(DISTINCT record_id) FROM issues WHERE source=? AND severity='review'", s),
            "rejected": _one(conn, "SELECT COUNT(*) FROM rejected WHERE source=?", s),
        })
    return rows


def overlap(conn: sqlite3.Connection) -> list[dict[str, Any]]:
    """Số mục từ chung giữa từng cặp nguồn (chỉ nguồn có mục từ)."""
    srcs = [r[0] for r in conn.execute("SELECT DISTINCT source FROM entry_sources ORDER BY 1")]
    out = []
    for i, a in enumerate(srcs):
        for b in srcs[i + 1:]:
            out.append({
                "a": a,
                "b": b,
                "shared_headwords": _one(
                    conn,
                    "SELECT COUNT(*) FROM (SELECT entry_id FROM entry_sources WHERE source=?"
                    " INTERSECT SELECT entry_id FROM entry_sources WHERE source=?)",
                    a, b,
                ),
            })
    return out


def quality(conn: sqlite3.Connection) -> dict[str, Any]:
    return {
        "issues_by_rule": [
            {"source": s, "type": t, "severity": sev, "rule": rule, "count": n}
            for s, t, sev, rule, n in conn.execute(
                "SELECT source, record_type, severity, rule, COUNT(*) FROM issues"
                " GROUP BY 1,2,3,4 ORDER BY 5 DESC"
            )
        ],
        "imports": [
            {"source": s, "raw_sha256": h, "status": st, "finished_at": f, "stats": json.loads(js or "{}")}
            for s, h, st, f, js in conn.execute(
                "SELECT source, raw_sha256, status, finished_at, stats_json FROM imports ORDER BY source"
            )
        ],
        "missing": {
            "headwords_without_vi": _one(
                conn,
                "SELECT COUNT(*) FROM entries e WHERE e.language='en' AND NOT EXISTS (SELECT 1 FROM"
                " senses s JOIN translations t ON t.sense_id=s.sense_id WHERE s.entry_id=e.entry_id)",
            ),
            "headwords_without_en_definition": _one(
                conn,
                "SELECT COUNT(*) FROM entries e WHERE e.language='en' AND NOT EXISTS (SELECT 1 FROM"
                " senses s WHERE s.entry_id=e.entry_id AND s.definition_lang='en')",
            ),
            "headwords_without_ipa": _one(
                conn,
                "SELECT COUNT(*) FROM entries e WHERE NOT EXISTS (SELECT 1 FROM pronunciations p"
                " WHERE p.entry_id=e.entry_id)",
            ),
        },
    }


def full_report(conn: sqlite3.Connection) -> dict[str, Any]:
    return {
        "coverage": coverage(conn),
        "sources": source_contribution(conn),
        "overlap": overlap(conn),
        "quality": quality(conn),
    }


def to_markdown(report: dict[str, Any]) -> str:
    c = report["coverage"]
    lines = ["# Báo cáo dữ liệu từ vựng", "", "## Độ phủ", "", "| Chỉ số | Số |", "|---|---|"]
    for k, val in c.items():
        if not isinstance(val, dict):
            lines.append(f"| {k} | {val} |")
    lines += ["", "### Từ loại", "", "| Từ loại | Nghĩa |", "|---|---|"]
    lines += [f"| {k} | {n} |" for k, n in c["pos"].items()]
    lines += ["", "### Quan hệ", "", "| Loại | Số |", "|---|---|"]
    lines += [f"| {k} | {n} |" for k, n in c["relations"].items()]
    lines += [
        "", "## Đóng góp từng nguồn", "",
        "| Nguồn | Phân phối | Mục từ | Chỉ nguồn này có | Nghĩa | Dịch vi | Ví dụ | IPA | Cặp câu | Xem lại | Loại |",
        "|---|---|---|---|---|---|---|---|---|---|---|",
    ]
    for s in report["sources"]:
        lines.append(
            f"| {s['source']} | {s['distributable']} | {s['headwords']} | {s['headwords_only_here']} | "
            f"{s['senses']} | {s['translations']} | {s['examples']} | {s['pronunciations']} | "
            f"{s['sentence_pairs']} | {s['review']} | {s['rejected']} |"
        )
    lines += ["", "## Chồng lấn mục từ", "", "| A | B | Chung |", "|---|---|---|"]
    lines += [f"| {o['a']} | {o['b']} | {o['shared_headwords']} |" for o in report["overlap"]]
    q = report["quality"]
    lines += ["", "## Thiếu", "", "| Trường | Số mục từ |", "|---|---|"]
    lines += [f"| {k} | {n} |" for k, n in q["missing"].items()]
    lines += ["", "## Vấn đề theo luật", "", "| Nguồn | Loại | Mức | Luật | Số |", "|---|---|---|---|---|"]
    lines += [
        f"| {i['source']} | {i['type']} | {i['severity']} | {i['rule']} | {i['count']} |"
        for i in q["issues_by_rule"]
    ]
    return "\n".join(lines) + "\n"
