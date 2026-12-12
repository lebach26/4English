#!/usr/bin/env python3
"""Dọn file generated "mồ côi" trong monorepo.

VẤN ĐỀ GIẢI QUYẾT
-----------------
Các file do build_runner sinh ra (`*.freezed.dart`, `*.g.dart`, `*.gr.dart`,
`*.config.dart`) bị .gitignore, nên chúng KHÔNG đi theo branch. Khi bạn
`git checkout` sang branch khác, file sinh ra từ branch cũ vẫn nằm lại trong
working tree — nhưng file nguồn của chúng thì không còn.

Hậu quả: hàng trăm lỗi compile khó hiểu. Ví dụ thật đã xảy ra trong repo này:
  - `app_database.g.dart` mồ côi -> ~600 lỗi
  - 18 file `wheel*.freezed.dart` từ branch lucky_wheels còn sót khi sang
    branch aiWallet -> 725 lỗi

CÁCH NHẬN BIẾT MỒ CÔI
---------------------
Với mỗi `X.freezed.dart` / `X.g.dart` / `X.gr.dart` / `X.config.dart`,
file nguồn tương ứng phải là `X.dart`. Nếu `X.dart` không tồn tại -> mồ côi.

NGOẠI LỆ (KHÔNG được xoá)
-------------------------
Một số generator sinh file không có nguồn 1-1, xoá đi sẽ vỡ build:
  - `objectbox.g.dart`  : ObjectBox sinh từ annotation của các entity
  - `*.gen.dart`        : flutter_gen sinh từ assets/fonts
Danh sách này nằm ở KEEP_ALWAYS bên dưới.

CÁCH DÙNG
---------
    python3 tools/clean_orphans.py            # chỉ liệt kê, KHÔNG xoá
    python3 tools/clean_orphans.py --apply    # xoá thật
    python3 tools/clean_orphans.py --apply --with-cache
                                              # xoá kèm .dart_tool/build

`--with-cache` xoá luôn cache của build_runner. Cần dùng khi gặp lỗi
"Invalid kernel binary format version" (cache biên dịch bằng Dart SDK cũ).
"""

from __future__ import annotations

import argparse
import os
import shutil
import sys

# Thư mục gốc repo = cha của tools/
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Các module trong monorepo
MODULES = ["app", "domain", "data", "shared", "resources"]

# Hậu tố của file generated theo dạng <nguồn>.<hậu tố>
GENERATED_SUFFIXES = (
    ".freezed.dart",
    ".g.dart",
    ".gr.dart",
    ".config.dart",
    ".mocks.dart",
)

# File generated KHÔNG có nguồn 1-1 -> tuyệt đối không xoá
KEEP_ALWAYS = {
    "objectbox.g.dart",  # ObjectBox sinh từ annotation entity
}

# Không quét vào các thư mục này
SKIP_DIRS = {".git", ".dart_tool", "build", "ios", "android", ".idea", ".vscode"}


def source_of(path: str) -> str | None:
    """Trả về đường dẫn file nguồn tương ứng, hoặc None nếu không khớp mẫu."""
    for suffix in GENERATED_SUFFIXES:
        if path.endswith(suffix):
            return path[: -len(suffix)] + ".dart"
    return None


def find_orphans() -> list[tuple[str, str]]:
    """Tìm các file generated mồ côi. Trả về list (file_generated, nguồn_thiếu)."""
    orphans: list[tuple[str, str]] = []

    for module in MODULES:
        module_path = os.path.join(ROOT, module)
        if not os.path.isdir(module_path):
            continue

        for dirpath, dirnames, filenames in os.walk(module_path):
            # Loại thư mục không cần quét (sửa in-place để os.walk bỏ qua)
            dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]

            for filename in filenames:
                if filename in KEEP_ALWAYS:
                    continue

                full_path = os.path.join(dirpath, filename)
                source = source_of(full_path)

                if source is not None and not os.path.isfile(source):
                    orphans.append((full_path, source))

    return sorted(orphans)


def find_build_caches() -> list[str]:
    """Tìm các thư mục cache .dart_tool/build của từng module."""
    caches = []
    for module in MODULES:
        cache = os.path.join(ROOT, module, ".dart_tool", "build")
        if os.path.isdir(cache):
            caches.append(cache)
    return caches


def rel(path: str) -> str:
    return os.path.relpath(path, ROOT)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Dọn file generated mồ côi sau khi đổi branch.",
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Xoá thật. Không có cờ này thì chỉ liệt kê (dry-run).",
    )
    parser.add_argument(
        "--with-cache",
        action="store_true",
        help="Xoá luôn .dart_tool/build (dùng khi lỗi Invalid kernel binary).",
    )
    args = parser.parse_args()

    orphans = find_orphans()
    caches = find_build_caches() if args.with_cache else []

    if not orphans and not caches:
        print("Sach: khong co file generated mo coi.")
        return 0

    if orphans:
        print(f"Tim thay {len(orphans)} file generated mo coi:")
        for generated, source in orphans:
            print(f"  {rel(generated)}")
            print(f"      thieu nguon: {rel(source)}")
    else:
        print("Khong co file generated mo coi.")

    if caches:
        print(f"\nCache build_runner se xoa ({len(caches)}):")
        for cache in caches:
            print(f"  {rel(cache)}")

    if not args.apply:
        print("\n[DRY-RUN] Chua xoa gi. Chay lai voi --apply de xoa that.")
        return 0

    removed = 0
    for generated, _ in orphans:
        try:
            os.remove(generated)
            removed += 1
        except OSError as error:
            print(f"  LOI khi xoa {rel(generated)}: {error}", file=sys.stderr)

    for cache in caches:
        try:
            shutil.rmtree(cache)
        except OSError as error:
            print(f"  LOI khi xoa {rel(cache)}: {error}", file=sys.stderr)

    print(f"\nDa xoa {removed} file mo coi", end="")
    print(f" va {len(caches)} cache build." if caches else ".")
    print("\nBuoc tiep theo: chay lai code generation")
    print("  make force_build_all      (hoac make sync)")

    return 0


if __name__ == "__main__":
    sys.exit(main())
