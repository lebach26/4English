#!/usr/bin/env python3
"""Đổi "bundle identity" của app sang một dự án mới.

DÙNG KHI NÀO
------------
Bạn tách nhánh mới từ `main` để làm một dự án khác (như đã làm với
projects/aiWallet, projects/lucky_wheels). Sau khi tách nhánh, app vẫn mang
định danh của template (`jp.flutter.app`, "Msb Corp"). Script này đổi toàn bộ
định danh sang dự án mới, trên cả Android và iOS, cho mọi flavor.

NHỮNG GÌ ĐƯỢC SỬA
-----------------
Android — app/android/app/build.gradle
  * namespace                                   (AGP 8+ bắt buộc)
  * defaultConfig.applicationId
  * applicationId của từng flavor  -> <base>[.dev|.qa|.stg] / <base> cho prod
  * manifestPlaceholders["applicationName"]     (tên hiển thị theo flavor)

iOS — app/ios/Flutter/<Flavor>.xcconfig
  * PRODUCT_BUNDLE_IDENTIFIER
  * APP_DISPLAY_NAME

Quy ước suffix applicationId theo flavor (giữ đúng như template):
    develop -> <base>.dev
    qa      -> <base>.qa
    staging -> <base>.stg
    production -> <base>   (không suffix)

CÁCH DÙNG
---------
    # Xem trước, không ghi file
    python3 tools/new_bundle.py --id vn.com.myapp.app --name "My App"

    # Ghi thật
    python3 tools/new_bundle.py --id vn.com.myapp.app --name "My App" --apply

    # Chỉ đổi iOS bundle id khác Android (nếu cần)
    python3 tools/new_bundle.py --id vn.com.myapp.app --name "My App" \
        --ios-id vn.com.myapp.ios --apply

SAU KHI CHẠY
------------
    flutter clean && make pub_get
    make run_dev

LƯU Ý: script chỉ đổi ĐỊNH DANH. Icon và splash phải cập nhật riêng:
    make update_app_icon     (cấu hình ở app/app_icon/app-icon.yaml)
    make update_splash       (cấu hình ở app/splash/splash.yaml)
"""

from __future__ import annotations

import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

GRADLE_PATH = os.path.join(ROOT, "app", "android", "app", "build.gradle")
IOS_FLUTTER_DIR = os.path.join(ROOT, "app", "ios", "Flutter")

# flavor -> (suffix applicationId, hậu tố tên hiển thị, tên file xcconfig)
# xcconfig chỉ tồn tại cho Develop/Production trong template hiện tại.
FLAVORS = {
    "develop": (".dev", "Develop", "Develop.xcconfig"),
    "qa": (".qa", "Qa", None),
    "staging": (".stg", "Staging", None),
    "production": ("", "Production", "Production.xcconfig"),
}

BUNDLE_ID_RE = re.compile(r"^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$")


class Change:
    """Một thay đổi trên file, để in preview trước khi ghi."""

    def __init__(self, path: str, before: str, after: str):
        self.path = path
        self.before = before
        self.after = after

    @property
    def changed(self) -> bool:
        return self.before != self.after


def validate_bundle_id(value: str) -> str:
    if not BUNDLE_ID_RE.match(value):
        raise argparse.ArgumentTypeError(
            f"'{value}' khong phai bundle id hop le. "
            "Vi du dung: vn.com.myapp.app"
        )
    return value


def patch_gradle(content: str, base_id: str, app_name: str) -> str:
    """Đổi namespace + applicationId + applicationName trong build.gradle."""
    # namespace "..."  (AGP 8+; có thể không tồn tại nếu còn AGP 7)
    content = re.sub(
        r'(namespace\s+")[^"]+(")',
        rf"\g<1>{base_id}\g<2>",
        content,
    )

    # defaultConfig { applicationId "..." } — applicationId đầu tiên trong file
    content = re.sub(
        r'(applicationId\s+")[^"]+(")',
        rf"\g<1>{base_id}\g<2>",
        content,
        count=1,
    )

    # applicationId + applicationName của từng flavor.
    # Bám theo block `<flavor> { ... }` để không sửa lẫn sang flavor khác.
    for flavor, (suffix, name_suffix, _) in FLAVORS.items():
        pattern = re.compile(
            rf"(\b{flavor}\s*\{{)(.*?)(\n        \}})",
            re.DOTALL,
        )

        def replace_block(match: re.Match) -> str:
            body = match.group(2)
            body = re.sub(
                r'(applicationId\s+")[^"]+(")',
                rf"\g<1>{base_id}{suffix}\g<2>",
                body,
            )
            body = re.sub(
                r'(manifestPlaceholders\["applicationName"\]\s*=\s*")[^"]+(")',
                rf"\g<1>{name_suffix}\g<2>",
                body,
            )
            return match.group(1) + body + match.group(3)

        content = pattern.sub(replace_block, content, count=1)

    return content


def patch_xcconfig(content: str, bundle_id: str, display_name: str) -> str:
    """Đổi PRODUCT_BUNDLE_IDENTIFIER + APP_DISPLAY_NAME trong xcconfig."""
    content = re.sub(
        r"^(PRODUCT_BUNDLE_IDENTIFIER=).*$",
        rf"\g<1>{bundle_id}",
        content,
        flags=re.MULTILINE,
    )
    content = re.sub(
        r"^(APP_DISPLAY_NAME=).*$",
        rf"\g<1>{display_name}",
        content,
        flags=re.MULTILINE,
    )
    return content


def collect_changes(base_id: str, ios_id: str, app_name: str) -> list[Change]:
    changes: list[Change] = []

    # Android
    if os.path.isfile(GRADLE_PATH):
        with open(GRADLE_PATH, encoding="utf-8") as handle:
            before = handle.read()
        changes.append(Change(GRADLE_PATH, before, patch_gradle(before, base_id, app_name)))
    else:
        print(f"CANH BAO: khong thay {os.path.relpath(GRADLE_PATH, ROOT)}", file=sys.stderr)

    # iOS
    for flavor, (suffix, name_suffix, xcconfig) in FLAVORS.items():
        if xcconfig is None:
            continue
        path = os.path.join(IOS_FLUTTER_DIR, xcconfig)
        if not os.path.isfile(path):
            print(f"CANH BAO: khong thay ios/Flutter/{xcconfig}", file=sys.stderr)
            continue
        with open(path, encoding="utf-8") as handle:
            before = handle.read()
        after = patch_xcconfig(
            before,
            f"{ios_id}{suffix}",
            f"{app_name} {name_suffix}",
        )
        changes.append(Change(path, before, after))

    return changes


def show_diff(change: Change) -> None:
    """In các dòng thực sự đổi, cho dễ soát."""
    before_lines = change.before.splitlines()
    after_lines = change.after.splitlines()

    print(f"\n--- {os.path.relpath(change.path, ROOT)}")
    for old, new in zip(before_lines, after_lines):
        if old != new:
            print(f"  - {old.strip()}")
            print(f"  + {new.strip()}")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Doi bundle identity cua app sang du an moi.",
    )
    parser.add_argument(
        "--id",
        required=True,
        type=validate_bundle_id,
        metavar="BUNDLE_ID",
        help="Bundle id goc, vi du vn.com.myapp.app",
    )
    parser.add_argument(
        "--name",
        required=True,
        metavar="APP_NAME",
        help='Ten hien thi, vi du "My App"',
    )
    parser.add_argument(
        "--ios-id",
        type=validate_bundle_id,
        metavar="BUNDLE_ID",
        help="Bundle id rieng cho iOS (mac dinh dung chung voi --id)",
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Ghi file that. Khong co co nay thi chi xem truoc.",
    )
    args = parser.parse_args()

    ios_id = args.ios_id or args.id

    print("Bundle identity moi:")
    print(f"  Android namespace / applicationId : {args.id}")
    print(f"  iOS PRODUCT_BUNDLE_IDENTIFIER     : {ios_id}")
    print(f"  Ten hien thi                      : {args.name}")
    print("\nSuffix theo flavor:")
    for flavor, (suffix, name_suffix, _) in FLAVORS.items():
        print(f"  {flavor:<11} -> {args.id}{suffix:<5}  ({args.name} {name_suffix})")

    changes = [c for c in collect_changes(args.id, ios_id, args.name) if c.changed]

    if not changes:
        print("\nKhong co gi thay doi (co the da dung dinh danh nay san).")
        return 0

    for change in changes:
        show_diff(change)

    if not args.apply:
        print("\n[DRY-RUN] Chua ghi file. Chay lai voi --apply de ap dung.")
        return 0

    for change in changes:
        with open(change.path, "w", encoding="utf-8") as handle:
            handle.write(change.after)

    print(f"\nDa cap nhat {len(changes)} file.")
    print("\nBuoc tiep theo:")
    print("  flutter clean && make pub_get")
    print("  make update_app_icon      # neu doi icon")
    print("  make update_splash        # neu doi splash")
    print("  make run_dev")
    print("\nLUU Y: neu dang o AGP 7 (khong co dong `namespace`), kiem tra lai")
    print("applicationId trong AndroidManifest.xml neu co khai bao cung.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
