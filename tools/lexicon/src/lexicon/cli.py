"""Dòng lệnh: `python -m lexicon <lệnh>`.

    sources                     liệt kê + kiểm tra sổ nguồn
    fetch   [--sources a,b]     tải tệp thô (tải tiếp khi bị ngắt)
    build   [--sources a,b]     đọc → kiểm tra → chống trùng → nhập kho
    report                      in báo cáo độ phủ/chất lượng
    export  --out DIR [--profile distributable|full]
    run     [--sources a,b] --out DIR   fetch + build + export

Tùy chọn chung: --data-dir (mặc định ./data), --dry-run, --force, -v.
"""

from __future__ import annotations

import argparse
import json
import logging
import sys
from pathlib import Path

from . import export as exporter
from . import reporting, storage
from .ingestion import Downloader, FetchError, latest_files
from .registry import Source, load_registry, validate_registry
from .sources import PARSERS

log = logging.getLogger("lexicon")


def _select(sources: dict[str, Source], wanted: str | None) -> list[Source]:
    if wanted:
        keys = [k.strip() for k in wanted.split(",") if k.strip()]
        unknown = [k for k in keys if k not in sources]
        if unknown:
            raise SystemExit(f"Nguồn không có trong sổ: {', '.join(unknown)}")
        chosen = [sources[k] for k in keys]
    else:
        chosen = [s for s in sources.values() if s.implemented]
    not_impl = [s.key for s in chosen if not s.implemented or s.key not in PARSERS]
    if not_impl:
        raise SystemExit(f"Nguồn chưa có bộ đọc: {', '.join(not_impl)}")
    return chosen


def cmd_sources(args: argparse.Namespace, sources: dict[str, Source]) -> int:
    for s in sources.values():
        print(f"{s.key:16} tier {s.tier}  {s.status:12} distributable={s.distributable:10} {s.license.get('id')}")
    problems = validate_registry(sources)
    for p in problems:
        print(f"LỖI CẤU HÌNH: {p}", file=sys.stderr)
    return 1 if problems else 0


def cmd_fetch(args: argparse.Namespace, sources: dict[str, Source]) -> int:
    dl = Downloader(args.data_dir / "raw")
    failed = 0
    for s in _select(sources, args.sources):
        try:
            for f in dl.fetch(s, dry_run=args.dry_run):
                print(f"{s.key}: {f.name} {f.size} B sha256={f.sha256[:12]}")
        except FetchError as e:
            failed += 1
            log.error("%s: %s", s.key, e)
    return 1 if failed else 0


def cmd_build(args: argparse.Namespace, sources: dict[str, Source]) -> int:
    chosen = _select(sources, args.sources)
    conn = storage.connect(args.data_dir / "lexicon.sqlite")
    storage.register_sources(conn, sources.values())
    failed = 0
    for s in chosen:
        files = latest_files(args.data_dir / "raw", s.key)
        if len(files) < len(s.files):
            log.error("%s: thiếu tệp thô (chạy `fetch` trước)", s.key)
            failed += 1
            continue
        fp = storage.raw_fingerprint(f.sha256 for f in files.values())
        if not args.force and storage.already_imported(conn, s.key, fp):
            print(f"{s.key}: đã nhập với cùng dữ liệu thô — bỏ qua (dùng --force để nhập lại)")
            continue
        if args.dry_run:
            print(f"[dry-run] {s.key}: sẽ nhập {', '.join(files)}")
            continue
        stats = storage.import_source(
            conn, s, PARSERS[s.key]({n: f.path for n, f in files.items()}, s.key), fp
        )
        keep = {k: v for k, v in sorted(stats.items()) if not k.startswith("issue.")}
        print(f"{s.key}: {json.dumps(keep, ensure_ascii=False)}")
    print(json.dumps(storage.table_counts(conn), ensure_ascii=False))
    conn.close()
    return 1 if failed else 0


def cmd_report(args: argparse.Namespace, sources: dict[str, Source]) -> int:
    conn = storage.connect(args.data_dir / "lexicon.sqlite")
    print(reporting.to_markdown(reporting.full_report(conn)))
    return 0


def cmd_export(args: argparse.Namespace, sources: dict[str, Source]) -> int:
    if args.dry_run:
        print(f"[dry-run] sẽ xuất profile={args.profile} vào {args.out}")
        return 0
    manifest = exporter.export(args.data_dir / "lexicon.sqlite", args.out, args.profile)
    print(json.dumps(manifest["counts"], ensure_ascii=False))
    return 0


def cmd_run(args: argparse.Namespace, sources: dict[str, Source]) -> int:
    code = cmd_fetch(args, sources) or cmd_build(args, sources)
    if code:
        return code
    return cmd_export(args, sources)


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(prog="lexicon")
    p.add_argument("--data-dir", type=Path, default=Path("data"))
    p.add_argument("--config", type=Path, default=None)
    p.add_argument("-v", "--verbose", action="store_true")
    sub = p.add_subparsers(dest="cmd", required=True)
    for name in ("sources", "fetch", "build", "report", "export", "run"):
        sp = sub.add_parser(name)
        sp.add_argument("--sources", default=None)
        sp.add_argument("--dry-run", action="store_true")
        sp.add_argument("--force", action="store_true")
        if name in {"export", "run"}:
            sp.add_argument("--out", type=Path, default=Path("data/export"))
            sp.add_argument("--profile", choices=["distributable", "full"], default="distributable")
    args = p.parse_args(argv)
    logging.basicConfig(
        level=logging.DEBUG if args.verbose else logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    sources = load_registry(args.config) if args.config else load_registry()
    handler = {
        "sources": cmd_sources,
        "fetch": cmd_fetch,
        "build": cmd_build,
        "report": cmd_report,
        "export": cmd_export,
        "run": cmd_run,
    }[args.cmd]
    return handler(args, sources)


if __name__ == "__main__":  # pragma: no cover
    raise SystemExit(main())
