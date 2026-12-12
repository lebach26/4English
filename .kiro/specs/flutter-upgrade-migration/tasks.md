# Implementation Plan: Nâng cấp Dart, Flutter & Dependencies (flutter-upgrade-migration)

## Overview

Kế hoạch này chuyển tài liệu thiết kế thành chuỗi task code hóa, thực thi theo từng giai đoạn tăng dần (Phase 0 → Phase 5), KHÔNG big-bang. Mỗi giai đoạn kết thúc bằng một **Checkpoint** chạy tuần tự `make pub_get` → `make force_build_all` → `make analyze` → `make test` (mã thoát 0 mới được sang giai đoạn kế tiếp), và là một commit có nghĩa. Toàn bộ công việc thực hiện trên nhánh `upgrade/flutter-latest` tách từ `main`, sau đó merge xuôi `main` → các Nhánh_Project.

**Môi trường thực thi:** Mac mini (macOS). Mọi lệnh terminal trong tài liệu này là lệnh shell thực tế cho macOS (zsh/bash). Dùng **FVM** để ghim CHÍNH XÁC version Flutter ở mỗi mốc — sau khi `fvm use <version>`, chạy Flutter qua `fvm flutter ...` / `fvm dart ...`. Để các target `make`/`melos` dùng đúng Flutter đã ghim, đảm bảo `fvm flutter` đứng đầu PATH hoặc chạy bọc qua `fvm exec` (ví dụ `fvm exec make pub_get`).

**Lộ trình version (đã xác minh tới 06/2026):**

- Flutter stable mới nhất = **3.44.x (Dart 3.12)** — đây là đích cuối ("latest stable").
- Ánh xạ Flutter ↔ Dart cho stepped upgrade: 3.10.x→Dart 3.0 (mốc Dart 3 đầu tiên, mốc B quan trọng nhất), 3.13.x→3.1, 3.16.x→3.2, 3.19.x→3.3 (Material 3 mặc định, `PopScope`), 3.22.x→3.4, 3.24.x→3.5, 3.27.x→3.6, 3.29.x→3.7, 3.32.x→3.8, 3.35.x→3.9, 3.44.x→3.12.
- **Đường đi từng mốc khuyến nghị:** `3.7.1 → 3.10.6 → 3.19.6 → 3.24.5 → 3.29.3 → 3.35.5 → 3.44.0`. (Các patch là ví dụ cụ thể; xác nhận patch mới nhất của từng minor bằng `fvm releases | grep <minor>` trước khi cài.)
- `environment.sdk` đích `">=3.5.0 <4.0.0"` tương ứng **Flutter 3.24+**, nên việc bump SDK constraint ở Phase 1 khớp với thời điểm chạm mốc 3.24.5.

Quy ước:

- Task có hậu tố `*` là task kiểm thử/xác minh tùy chọn (có thể bỏ qua cho MVP), agent KHÔNG tự triển khai.
- File generated (`*.g.dart`, `*.freezed.dart`, `*.gr.dart`, `*.config.dart`, `*.mocks.dart`, `generated/`) luôn được tái tạo qua build_runner/l10n, không sửa tay (Requirement 16).
- Lệnh chạy dài (run app, watch) phải do người dùng tự chạy thủ công; task verify dùng test tự động thay cho smoke test bằng tay.

## Tasks

- [ ] 1. Phase 0 — Chuẩn bị môi trường Mac, Baseline & thiết lập Git
  - [ ] 1.1 Cài đặt toolchain trên Mac mini (Homebrew, Xcode, FVM, JDK 17, CocoaPods, lcov)
    - Cài Homebrew (nếu chưa có): `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
    - Cài Xcode từ App Store, rồi cài command line tools: `xcode-select --install` và chấp nhận license: `sudo xcodebuild -license accept`
    - Cài CocoaPods: `sudo gem install cocoapods` (hoặc `brew install cocoapods`); kiểm tra: `pod --version`
    - Cài JDK 17 (Flutter 3.44 cần JDK 17): `brew install --cask temurin@17`; kiểm tra `java -version` (phải in `17.x`)
    - Cài FVM (Flutter Version Management): `brew tap leoafarias/fvm && brew install fvm`; kiểm tra `fvm --version`
    - Cài lcov (cho `make test_coverage`): `brew install lcov`; kiểm tra `lcov --version` và `genhtml --version`
    - Cài Melos global (project hiện dùng 2.8.0, sẽ nâng `^6.x` ở Phase 5): `dart pub global activate melos`
    - (Apple Silicon, nếu CocoaPods/native cũ lỗi) cài Rosetta: `sudo softwareupdate --install-rosetta --agree-to-license`
    - _Requirements: 12.5, 13.2_

  - [ ] 1.2 Tạo nhánh làm việc và cấu hình Git cho merge-forward
    - Tạo nhánh `upgrade/flutter-latest` tách từ HEAD hiện tại của `main` (không commit trực tiếp lên `main`): `git checkout main && git pull && git checkout -b upgrade/flutter-latest`
    - Cấu hình line-ending để không phá shebang `.sh` (repo gốc tạo trên Windows): `git config core.autocrlf input`
    - Cấp quyền thực thi cho script tools (Windows strip mất bit +x): `chmod +x tools/*.sh` rồi commit bit mode: `git update-index --chmod=+x tools/*.sh`
    - Thêm/cập nhật `.gitattributes` đánh dấu File_Generated là `linguist-generated=true`: thêm các dòng `*.g.dart linguist-generated=true`, `*.freezed.dart linguist-generated=true`, `*.gr.dart linguist-generated=true`, `*.config.dart linguist-generated=true`
    - _Requirements: 14.1, 15.2_

  - [ ] 1.3 Ghi nhận Baseline test pass (Phase 0)
    - Ghim Flutter hiện tại để baseline ổn định: `fvm install 3.7.1 && fvm use 3.7.1` (tạo `.fvmrc`), bootstrap: `fvm exec make pub_get`
    - Chạy `fvm exec make test` trên trạng thái hiện tại, ghi số test pass vào file theo dõi `.kiro/specs/flutter-upgrade-migration/baseline.md`
    - Ghi nhận trạng thái `fvm exec make analyze` hiện tại (số error/warning) vào cùng file để so sánh sau này
    - _Requirements: 3.5, 14.5_

  - [ ]\* 1.4 Viết script xác minh SDK constraint đồng nhất giữa 5 module
    - **Property 5: SDK đồng nhất**
    - **Validates: Requirements 1.3**
    - Tạo `tools/verify_sdk_uniform.dart` đọc `environment.sdk` và `environment.flutter` của 5 pubspec (`domain/pubspec.yaml`, `data/pubspec.yaml`, `resources/pubspec.yaml`, `shared/pubspec.yaml`, `app/pubspec.yaml`), so sánh byte-for-byte, `exit(1)` nếu lệch
    - Chạy bằng: `fvm dart run tools/verify_sdk_uniform.dart`
    - _Requirements: 1.3, 1.5_

  - [ ]\* 1.5 Viết script xác minh codegen idempotent
    - **Property 2: Codegen idempotent**
    - **Validates: Requirements 16.2**
    - Tạo script `tools/verify_codegen_idempotent.sh`: chạy `fvm exec make force_build_all` hai lần rồi `git diff --exit-code -- '**/*.g.dart' '**/*.freezed.dart' '**/*.gr.dart' '**/*.config.dart'` (mã thoát khác 0 nếu có diff)
    - Cấp quyền: `chmod +x tools/verify_codegen_idempotent.sh`
    - _Requirements: 16.2, 3.3_

- [ ] 2. Phase 1 — Dart 3 + Flutter SDK trung gian + toolchain codegen + freezed 3
  - [ ] 2.1 Cập nhật khối environment trên 5 module
    - Trên 5 file `pubspec.yaml` (`domain`, `data`, `resources`, `shared`, `app`) đặt CHÍNH XÁC chuỗi: `sdk: ">=3.5.0 <4.0.0"` và `flutter: ">=3.24.0"` trong khối `environment:`, trong cùng MỘT commit
    - Lưu ý: SDK `>=3.5.0` ứng với Flutter 3.24+, nên giá trị này chỉ "đạt được" khi đã lên tới mốc 3.24.5 ở task 2.4 (tại các mốc trung gian thấp hơn như 3.10.6 có thể tạm dùng `">=3.0.0 <4.0.0"` rồi siết lại — ghi nhận quyết định vào `baseline.md`)
    - Nếu một module thiếu khối `environment.sdk`/`environment.flutter`: rollback toàn bộ 5 file (`git checkout -- '**/pubspec.yaml'`) và báo lỗi module thiếu
    - Xác minh đồng nhất: `fvm dart run tools/verify_sdk_uniform.dart`
    - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5_

  - [ ] 2.2 Gỡ override toolchain ghim version cũ
    - Xóa khỏi mọi module các `dependency_overrides`: `analyzer: 5.13.0`, `build_resolvers: 2.0.9`, `dart_style: 2.2.5`
    - Chạy `fvm exec make pub_get`; nếu báo conflict: nâng package yêu cầu version cũ thay vì giữ override. Nếu chưa có bản tương thích Dart 3, giữ tạm override và ghi (package, version, lý do) vào `baseline.md`
    - _Requirements: 4.1, 4.3, 4.4_

  - [ ] 2.3 Nâng toolchain codegen lõi lên bản tương thích Dart 3
    - Đặt trong `dev_dependencies`/`dependencies` các version đích (xác nhận patch mới nhất bằng `fvm flutter pub outdated`): `build_runner: ^2.4.13`, `freezed: ^3.0.0`, `freezed_annotation: ^3.0.0`, `injectable: ^2.5.0`, `injectable_generator: ^2.6.2`, `json_serializable: ^6.8.0`, `json_annotation: ^4.9.0`, `flutter_gen_runner: ^5.8.0`, `intl_utils: ^2.8.7`, `intl: ^0.19.0`
    - Chạy `fvm exec make pub_get` xác nhận resolve không xung đột
    - _Requirements: 4.2, 4.3_

  - [ ] 2.4 Nâng Flutter SDK tới mốc trung gian Dart 3 đầu tiên + cấu hình FVM
    - Cài và ghim mốc B (Dart 3 đầu tiên): `fvm releases | grep 3.10` để xác nhận patch, rồi `fvm install 3.10.6 && fvm use 3.10.6` (cập nhật `.fvmrc` thành `{"flutter": "3.10.6"}`), KHÔNG nhảy thẳng latest
    - Commit file `.fvmrc` với giá trị bằng đúng mốc đang đạt tới (`3.10.6`)
    - Chạy tuần tự: `fvm exec make pub_get` → `fvm exec make force_build_all` → `fvm exec make analyze`; sửa deprecation tới khi 0 error
    - _Requirements: 12.1, 12.2, 12.3, 12.5_

  - [ ] 2.5 Migrate freezed 2 → 3 (sealed/abstract classes)
    - Chuyển mọi khai báo union class (`@freezed` có >1 factory constructor) sang `@freezed sealed class ...` theo cú pháp freezed 3
    - Cập nhật call site dùng `.when`/`.map` xử lý đầy đủ mọi nhánh khi compiler báo lỗi exhaustiveness (ưu tiên `switch` pattern matching của Dart 3)
    - Tái tạo `*.freezed.dart`: `fvm exec make force_build_all` (không sửa tay); nếu fail giữ nguyên file đã sinh và báo module/file lỗi
    - _Requirements: 6.1, 6.2, 6.3, 6.4_

  - [ ] 2.6 Sửa các lỗi/deprecation Dart 3 còn lại
    - Sửa cast/null-safety nghiêm hơn, class modifiers, API Flutter đã xóa ở mốc 3.10 (ví dụ `TextTheme.headline6` → `titleLarge`, `RaisedButton` → `ElevatedButton` nếu còn)
    - Chạy `fvm exec make analyze` tới khi 0 error
    - _Requirements: 4.5, 12.3, 6.5_

  - [ ]\* 2.7 Chạy script xác minh SDK đồng nhất
    - **Property 5: SDK đồng nhất**
    - **Validates: Requirements 1.3**
    - Chạy `fvm dart run tools/verify_sdk_uniform.dart` (mã thoát 0)
    - _Requirements: 1.3_

- [ ] 3. Checkpoint Phase 1 — Ensure all tests pass
  - Chạy tuần tự `fvm exec make pub_get` → `fvm exec make force_build_all` → `fvm exec make analyze` → `fvm exec make test`, mỗi bước phải mã thoát 0; `make test` 0 failure và không thấp hơn Baseline. Nếu một bước fail, dừng và giữ nguyên trạng thái phase. Tạo commit `git commit -m "chore(upgrade): phase 1 - Dart 3 + toolchain + freezed 3"`. Ask the user if questions arise. _Requirements: 2.3, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 4.5_

- [ ] 4. Phase 2 — Bump dependency không/ít breaking + gỡ override còn lại
  - [ ] 4.1 Nâng nhóm package ít breaking
    - Đặt version đích (xác nhận patch bằng `fvm flutter pub outdated`): `dio: ^5.7.0`, `rxdart: ^0.28.0`, `connectivity_plus: ^6.1.0`, `device_info_plus: ^11.2.0`, `package_info_plus: ^8.1.0`, `path_provider: ^2.1.5`, `share_plus: ^10.1.0`, `cached_network_image: ^3.4.1`, `image_picker: ^1.1.2`, `flutter_screenutil: ^5.9.3`, `decimal: ^3.0.2`, `url_launcher: ^6.3.1`, `bloc_test: ^10.0.0`, `mocktail: ^1.0.4`
    - Chạy `fvm exec make pub_get`; nếu package gây conflict: nâng lên version stable cao nhất resolve được và ghi lý do vào `baseline.md`
    - Sửa call site nhỏ bị đổi API: `Share.share(...)` → `SharePlus.instance.share(ShareParams(...))`; field đổi tên của `device_info_plus`; `decimal` 3.x đổi vài API toán học
    - _Requirements: 5.1, 5.2_

  - [ ] 4.2 Gỡ override `url_launcher_ios` và `sqflite`
    - Sau khi nâng `url_launcher` lên `^6.3.1`, xóa override `url_launcher_ios: 6.3.1`; xóa override `sqflite: 2.3.2`
    - Chạy `fvm exec make pub_get` xác nhận resolve không cần override
    - Nếu gỡ override làm tái xuất hiện conflict: khôi phục override đó và ghi nhận package yêu cầu giữ lại vào `baseline.md`
    - _Requirements: 5.3, 5.4, 5.5_

- [ ] 5. Checkpoint Phase 2 — Ensure all tests pass
  - Chạy `fvm exec make pub_get` → `fvm exec make force_build_all` → `fvm exec make analyze` → `fvm exec make test` (mã thoát 0, không dưới Baseline). Tạo commit `git commit -m "chore(upgrade): phase 2 - non-breaking bumps + remove overrides"`. Ask the user if questions arise. _Requirements: 2.3, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6_

- [ ] 6. Phase 3a — Migrate flutter_bloc 8 → 9
  - [ ] 6.1 Nâng flutter_bloc + bloc_test và sửa setup
    - Đặt `flutter_bloc: ^9.0.0` và đồng bộ `bloc_test: ^10.0.0` (đã nâng ở Phase 2); chạy `fvm exec make pub_get`
    - Kiểm tra `shared/lib` `BaseBloc`, `Bloc.observer`, typedef còn tương thích `on<Event>(transformer: log())`
    - Nếu `make pub_get`/`analyze`/`build_all` lỗi: dừng package này, giữ nguyên trạng thái, báo package + nguyên nhân
    - _Requirements: 10.1, 10.6_

  - [ ]\* 6.2 Chạy test xác nhận BaseBloc còn hoạt động
    - Chạy `fvm exec make test_shared` với 0 failure
    - _Requirements: 10.2_

- [ ] 7. Checkpoint Phase 3a — Ensure all tests pass
  - Chạy Checkpoint chuẩn (`fvm exec make pub_get` → `force_build_all` → `analyze` → `test`); tạo commit riêng `git commit -m "chore(upgrade): phase 3a - flutter_bloc 9"`. Ask the user if questions arise. _Requirements: 2.4, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6_

- [ ] 8. Phase 3b — Migrate auto_route 6 → 9
  - [ ] 8.1 Nâng auto_route + auto_route_generator và viết lại AppRouter
    - Đặt đồng thời cùng major: `auto_route: ^9.2.2` và `auto_route_generator: ^9.0.0` (xác nhận patch khớp nhau bằng `fvm flutter pub outdated`); chạy `fvm exec make pub_get`
    - Chuyển khai báo router sang class thật `class AppRouter extends RootStackRouter` với annotation `@AutoRouterConfig(replaceInRouteName: 'Page,Route')`, override `RouteType get defaultRouteType => const RouteType.material();` và getter `List<AutoRoute> get routes`
    - Cập nhật chữ ký `onNavigation(NavigationResolver resolver, StackRouter router)` của guards/middleware theo API v9 (`app/lib/navigation/middleware`)
    - _Requirements: 7.1, 7.2, 7.3_

  - [ ] 8.2 Tái tạo `*.gr.dart` và sửa call site navigation
    - Regen: `fvm exec make force_build_app` (hoặc `force_build_all`) — không sửa tay `*.gr.dart`
    - Sửa các call site `PageRouteInfo`/`context.router.push(...)`/`context.pushRoute(...)` báo lỗi sau regen
    - Nếu regen fail: dừng, giữ nguyên source, báo file + nguyên nhân
    - _Requirements: 7.4, 7.5, 7.6_

  - [ ]\* 8.3 Viết/chạy test navigation tự động
    - Test điều hướng các route chính bằng widget/integration test (thay cho smoke test thủ công); chạy `fvm exec make test_app`
    - _Requirements: 7.6_

- [ ] 9. Checkpoint Phase 3b — Ensure all tests pass
  - Chạy Checkpoint chuẩn (đặc biệt `fvm exec make analyze` 0 error navigation); tạo commit riêng `git commit -m "chore(upgrade): phase 3b - auto_route 9"`. Ask the user if questions arise. _Requirements: 2.4, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 7.6_

- [ ] 10. Phase 3c — Migrate objectbox dev 2.x → 4.x (bảo toàn dữ liệu)
  - [ ] 10.1 Backup Objectbox_Model trước khi nâng
    - Backup: `cp data/lib/src/repository/source/database/generated/objectbox-model.json data/lib/src/repository/source/database/generated/objectbox-model.json.bak`
    - Xác minh khớp byte-for-byte: `diff data/lib/src/repository/source/database/generated/objectbox-model.json{,.bak} && echo OK`
    - Nếu backup thất bại: dừng tiến trình nâng objectbox, giữ nguyên trạng thái
    - _Requirements: 8.1, 8.2_

  - [ ] 10.2 Nâng 3 package objectbox và regen binding giữ nguyên UID
    - Đặt cùng version 4.x giống hệt nhau (major.minor.patch): `objectbox: ^4.0.3`, `objectbox_flutter_libs: ^4.0.3`, `objectbox_generator: ^4.0.3`; chạy `fvm exec make pub_get`
    - Cài/cập nhật objectbox native lib cho host macOS (cần để chạy `make test_data`): `bash <(curl -s https://raw.githubusercontent.com/objectbox/objectbox-dart/main/install.sh)` (chạy ở repo root; chấp nhận tải `libobjectbox` cho host) — re-run sau khi nâng lên 4.x
    - Regen binding: `fvm exec make force_build_data`, GIỮ NGUYÊN 100% UID entity/property trong `objectbox-model.json` (không thêm/xóa/đổi UID)
    - Cập nhật API query đã đổi: `box.query(Entity_.name.equals('abc')).build()`, `QueryBuilder`, condition operators, nhớ `query.close()`
    - Nếu objectbox báo lỗi schema khi mở DB: khôi phục model từ backup `cp ...objectbox-model.json.bak ...objectbox-model.json`, báo entity/property gây lỗi
    - _Requirements: 8.3, 8.4, 8.5_

  - [ ]\* 10.3 Chạy test đọc/ghi database
    - Chạy `fvm exec make test_data`, toàn bộ test CRUD database pass với 0 failure (yêu cầu objectbox native lib host ở task 10.2)
    - _Requirements: 8.6_

- [ ] 11. Checkpoint Phase 3c — Ensure all tests pass
  - Chạy Checkpoint chuẩn + `fvm exec make test_data`; tạo commit riêng `git commit -m "chore(upgrade): phase 3c - objectbox 4"`. Ask the user if questions arise. _Requirements: 2.4, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 8.6_

- [ ] 12. Phase 3d — flutter_svg 2 + permission_handler 11 + infinite_scroll_pagination 4 + get_it 8
  - [ ] 12.1 Migrate flutter_svg 1.x → 2.x
    - Đặt `flutter_svg: ^2.0.10`; chạy `fvm exec make pub_get`
    - Thay `color: X` bằng `colorFilter: ColorFilter.mode(X, BlendMode.srcIn)` ở 100% lời gọi `SvgPicture.asset/network/string` (tìm bằng `grep -rn "SvgPicture" --include=*.dart app domain data shared`)
    - Regen tích hợp `flutter_gen` (cấu hình `flutter_svg: true`) tương thích 2.x: `fvm exec make force_build_all`; nếu regen fail thì dừng, báo lỗi, giữ code cũ
    - _Requirements: 9.1, 9.2, 9.3, 9.5_

  - [ ]\* 12.2 Xác minh build hai flavor sau flutter_svg
    - Biên dịch develop: `fvm exec make build_dev_apk`; biên dịch production: `fvm exec make build_prod_apk` (cả hai mã thoát 0)
    - _Requirements: 9.4_

  - [ ] 12.3 Migrate permission_handler 10 → 11
    - Đặt `permission_handler: ^11.3.1`; chạy `fvm exec make pub_get`
    - Cập nhật macro `PERMISSION_*` trong `post_install` của `app/ios/Podfile` cho các permission khai báo trong `app/ios/Runner/Info.plist` (ví dụ bật `PERMISSION_CAMERA=1`, `PERMISSION_PHOTOS=1`, `PERMISSION_LOCATION=1` qua `GCC_PREPROCESSOR_DEFINITIONS`)
    - Chạy pod (trong `app/ios`): `cd app/ios && pod repo update && pod install` (Apple Silicon, nếu lỗi: `arch -x86_64 pod install`)
    - Kiểm tra call site `Permission.xxx.request()` cho enum đổi/thêm
    - _Requirements: 10.3, 10.6_

  - [ ] 12.4 Migrate infinite_scroll_pagination → 4.x
    - Đặt `infinite_scroll_pagination: ^4.1.0`; chạy `fvm exec make pub_get`
    - Cập nhật call site `PagedChildBuilderDelegate` (đổi tên callback `newPageProgressIndicatorBuilder`/`firstPageErrorIndicatorBuilder`...) theo API mới
    - _Requirements: 10.4, 10.6_

  - [ ] 12.5 Migrate get_it 7 → 8 + injectable
    - Đặt `get_it: ^8.0.2`, đồng bộ `injectable: ^2.5.0` / `injectable_generator: ^2.6.2`; chạy `fvm exec make pub_get`
    - Regen DI config (`*.config.dart`): `fvm exec make force_build_all`
    - Cập nhật nơi đăng ký thủ công trong `app/lib/di` (`GetIt.instance`/`getIt.init()`) nếu signature đổi
    - _Requirements: 10.5, 10.6_

- [ ] 13. Checkpoint Phase 3d — Ensure all tests pass
  - Chạy Checkpoint chuẩn (`fvm exec make analyze` 0 cảnh báo deprecated về `color`); tạo commit riêng cho từng package nếu cần (ví dụ `chore(upgrade): phase 3d - flutter_svg 2`, `... permission_handler 11`, `... infinite_scroll_pagination 4`, `... get_it 8`). Ask the user if questions arise. _Requirements: 2.4, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 9.3_

- [ ] 14. Phase 4 — Thay dart_code_metrics + nâng flutter_lints 5
  - [ ] 14.1 Gỡ dart_code_metrics và nâng flutter_lints lên 5.x trên 5 module
    - Xóa `dart_code_metrics: 5.7.6` khỏi `dev_dependencies` của cả 5 module (không còn khai báo nào — kiểm tra `grep -rn "dart_code_metrics" --include=pubspec.yaml .`)
    - Đặt `flutter_lints: ^5.0.0` giống nhau trên cả 5 module; chạy `fvm exec make pub_get`
    - _Requirements: 11.1, 11.2_

  - [ ] 14.2 Cập nhật melos.yaml và makefile bỏ tham chiếu metrics
    - Trong `melos.yaml`: bỏ/đổi các script `metrics`, `metrics_*`, `check_unused_files`, `check_unused_l10n_*` (không còn `dart_code_metrics:metrics`). Nếu chuyển sang `dart_code_linter` (community fork), đổi lệnh `flutter pub run dart_code_metrics:metrics` → `dart run dart_code_linter:metrics`
    - Trong `makefile`: chỉnh target `metrics`, `lint`, `dart_code_metrics`, `check_unused_files` tương ứng (hoặc để `lint` chỉ chạy `analyze`)
    - Kiểm tra không còn tham chiếu: `grep -rn "dart_code_metrics" melos.yaml makefile`
    - _Requirements: 11.3_

  - [ ] 14.3 Cập nhật analysis_options.yaml
    - Loại bỏ cấu hình `dart_code_metrics`; thêm `analyzer.exclude` cho File_Generated (`**/*.g.dart`, `**/*.freezed.dart`, `**/*.gr.dart`, `**/*.config.dart`, `**/*.mocks.dart`, `**/generated/**`); giữ `include: package:flutter_lints/flutter.yaml` và mở rộng `linter.rules` thay cho metrics
    - _Requirements: 11.4_

- [ ] 15. Checkpoint Phase 4 — Ensure all tests pass
  - Chạy `fvm exec make analyze` 0 error trên 5 module + Checkpoint chuẩn; nếu lỗi thì dừng, báo module/error, giữ nguyên trạng thái. Tạo commit `git commit -m "chore(upgrade): phase 4 - remove dart_code_metrics + flutter_lints 5"`. Ask the user if questions arise. _Requirements: 2.3, 3.1, 3.4, 11.5, 11.6_

- [ ] 16. Phase 5 — Flutter latest + native Android/iOS + dọn dẹp + steering
  - [ ] 16.1 Nâng Flutter lên các mốc còn lại tới latest stable (3.44.x / Dart 3.12)
    - Lần lượt qua từng mốc (cập nhật `.fvmrc` + commit tại mỗi mốc): `fvm install 3.19.6 && fvm use 3.19.6` → mốc 3.24.5 → 3.29.3 → 3.35.5 → cuối cùng `fvm install 3.44.0 && fvm use 3.44.0` (xác nhận patch mới nhất bằng `fvm releases`)
    - Tại mỗi mốc chạy `fvm exec make pub_get` → `fvm exec make force_build_all` → `fvm exec make analyze`, sửa deprecation tới 0 error trước khi commit mốc (ví dụ tại 3.19: `WillPopScope` → `PopScope`, Material 3 mặc định; các bản sau: `Color.value`/`withOpacity` → `.withValues(...)`)
    - Nếu build/analyze fail tại một mốc thì dừng, không sang mốc kế
    - _Requirements: 12.1, 12.2, 12.3, 12.4, 12.5_

  - [ ] 16.2 Cập nhật native Android (Gradle/AGP/Kotlin/SDK/JDK 17)
    - `app/android/gradle/wrapper/gradle-wrapper.properties`: nâng `distributionUrl` từ `gradle-7.3.3` lên `gradle-8.9-all.zip` (Gradle 8.9+)
    - `app/android/build.gradle`: nâng AGP `com.android.tools.build:gradle:7.0.3` → `8.6.0` (hoặc cao hơn), giữ/nâng Kotlin `1.9.22` (≥1.9.22 OK cho Flutter 3.44)
    - `app/android/app/build.gradle`: `compileSdkVersion 33` → `compileSdk 35`, `targetSdkVersion 33` → `targetSdk 35`, giữ `minSdkVersion 26` (objectbox cần ≥23 nên 26 đạt yêu cầu); đổi `sourceCompatibility`/`targetCompatibility` `VERSION_1_8` → `VERSION_17` và `jvmTarget '1.8'` → `'17'`; đảm bảo `compileSdk` ≥ `targetSdk` ≥ `minSdk`
    - Cân nhắc migrate `app/android/app/build.gradle` từ kiểu cũ (`apply from: ".../flutter.gradle"` + `compileSdkVersion`) sang declarative `plugins {}` block theo template Android của Flutter 3.29+ nếu Gradle 8/AGP 8 yêu cầu (kiểm chứng bằng `fvm flutter create --platforms=android tmp_ref` để đối chiếu)
    - _Requirements: 13.1_

  - [ ] 16.3 Cập nhật native iOS (Podfile platform + pods) — chạy được trên Mac
    - `app/ios/Podfile`: nâng `platform :ios, '12.0'` → `'13.0'` (hoặc theo yêu cầu plugin mới của permission_handler/objectbox 4.x)
    - Chạy trong `app/ios`: `cd app/ios && pod repo update && pod install` (Apple Silicon nếu lỗi CocoaPods cũ: `arch -x86_64 pod install`)
    - Nếu `pod install`/`pod repo update` fail: dừng, giữ nguyên `Podfile`/`Podfile.lock`, chỉ rõ bước fail
    - _Requirements: 13.2, 13.3_

  - [ ] 16.4 Dọn dẹp dependency_overrides còn lại
    - Gỡ override còn tồn đọng không còn cần thiết khỏi 5 module; chạy `fvm exec make pub_get` xác nhận resolve không còn override thừa (kiểm tra `grep -rn "dependency_overrides" --include=pubspec.yaml .`)
    - _Requirements: 5.5, 4.4_

  - [ ] 16.5 Cập nhật steering tech.md
    - Cập nhật `.kiro/steering/tech.md`: Dart SDK (`>=3.5.0 <4.0.0` / Dart 3.12), Flutter `3.44.x`, Melos `^6.x` khớp `pubspec.yaml`/`melos.yaml`; thay `dart_code_metrics` bằng giải pháp lint/metrics mới (flutter_lints 5.x / dart_code_linter); cập nhật bảng "Key Libraries" với version mới (flutter_bloc 9, auto_route 9, freezed 3, objectbox 4, flutter_svg 2, get_it 8...)
    - Nếu một giá trị version không khớp: sửa cho khớp trước khi coi là hoàn tất
    - _Requirements: 17.1, 17.2, 17.3, 17.4_

  - [ ]\* 16.6 Xác minh build native develop
    - Chạy `fvm exec make build_dev_apk` mã thoát 0 và tạo ra APK flavor `develop`; nếu fail báo mục cấu hình native gây lỗi
    - _Requirements: 13.4, 13.5_

  - [ ]\* 16.7 Chạy script xác minh codegen idempotent
    - **Property 2: Codegen idempotent**
    - **Validates: Requirements 16.2**
    - Chạy `bash tools/verify_codegen_idempotent.sh` (mã thoát 0, 0 dòng diff)
    - _Requirements: 16.2, 16.3, 16.4_

- [ ] 17. Checkpoint Phase 5 — Ensure all tests pass
  - Chạy Checkpoint chuẩn đầy đủ (`fvm exec make pub_get` → `force_build_all` → `analyze` → `test`); tạo commit `git commit -m "chore(upgrade): phase 5 - flutter latest + native + cleanup + steering"`. Ask the user if questions arise. _Requirements: 2.3, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6_

- [ ] 18. Merge & merge-forward
  - [ ] 18.1 Merge upgrade/flutter-latest vào main
    - Khi toàn bộ Checkpoint Phase 1–5 đã pass: `git checkout main && git pull && git merge --no-ff upgrade/flutter-latest` (merge commit, không squash, không fast-forward); nếu còn Checkpoint chưa pass thì không merge
    - _Requirements: 14.2, 14.3_

  - [ ] 18.2 Thực hiện merge-forward main → Nhánh_Project và xử lý conflict
    - Với mỗi Nhánh_Project: `git checkout <project> && git pull && git merge origin/main` (không merge ngược về `main`)
    - Resolve conflict `pubspec.yaml`: lấy version từ `main`, giữ dependency riêng project, xóa override đã gỡ ở `main` (`analyzer`, `build_resolvers`, `dart_style`, `sqflite`, `url_launcher_ios`)
    - Resolve conflict File_Generated bằng `fvm exec make force_build_all` + `fvm exec make l10n` (không thủ công); hợp nhất `objectbox-model.json` giữ tất cả UID, ưu tiên UID `main` khi khác nhau
    - Nếu `fvm exec make pub_get` vẫn conflict sau resolve pubspec: dừng merge-forward, không commit tới khi resolve xong
    - _Requirements: 14.4, 15.1, 15.2, 15.3, 15.4, 15.6, 15.7_

  - [ ]\* 18.3 Xác minh Nhánh_Project sau merge-forward
    - Chạy `fvm exec make sync`, `fvm exec make analyze` (0 error), `fvm exec make test` (không dưới Baseline) và `fvm exec make test_data` (sau hợp nhất Objectbox_Model); coi merge-forward chưa hoàn tất tới khi tất cả pass
    - _Requirements: 14.5, 14.6, 15.5_

## Notes

- Task gắn `*` là tùy chọn (kiểm thử/xác minh) và có thể bỏ qua cho MVP; task triển khai lõi không bao giờ gắn `*`.
- Mỗi task tham chiếu các clause requirement cụ thể để truy vết.
- Mỗi giai đoạn kết thúc bằng Checkpoint chạy `make pub_get` → `make force_build_all` → `make analyze` → `make test` theo thứ tự, mã thoát 0 mới được sang giai đoạn kế (Requirement 3).
- Phase 3 tách riêng từng major breaking package thành commit riêng (Requirement 2.4).
- File generated luôn tái tạo từ source, không sửa tay (Requirement 16); các script verify (Property 2, 5) là tùy chọn nhưng giúp bắt lỗi sớm.
- Smoke test thủ công (chạy app) được thay bằng test tự động/biên dịch flavor theo ràng buộc coding-only.
- **Version & lộ trình (06/2026):** Flutter latest = 3.44.x (Dart 3.12). Stepped path FVM: `3.7.1 → 3.10.6 → 3.19.6 → 3.24.5 → 3.29.3 → 3.35.5 → 3.44.0`. Mốc B (3.10.x → Dart 3.0) là mốc Dart 3 đầu tiên, nhiều breaking nhất. `environment.sdk ">=3.5.0 <4.0.0"` ↔ Flutter 3.24+.
- **macOS (Mac mini):** dùng `fvm flutter`/`fvm exec` để chạy đúng version ghim; iOS pod chạy trong `app/ios`; objectbox cần native lib host cho `make test_data`; Apple Silicon có thể cần Rosetta + `arch -x86_64 pod install`.
- **Native targets cho Flutter 3.44:** Gradle 8.9+, AGP 8.6+, compileSdk/targetSdk 35, minSdk giữ 26 (objectbox ≥23), Java 17; iOS platform 13.0+.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1"] },
    { "id": 1, "tasks": ["1.2", "1.3", "1.4", "1.5"] },
    { "id": 2, "tasks": ["2.1"] },
    { "id": 3, "tasks": ["2.2"] },
    { "id": 4, "tasks": ["2.3"] },
    { "id": 5, "tasks": ["2.4"] },
    { "id": 6, "tasks": ["2.5"] },
    { "id": 7, "tasks": ["2.6", "2.7"] },
    { "id": 8, "tasks": ["4.1"] },
    { "id": 9, "tasks": ["4.2"] },
    { "id": 10, "tasks": ["6.1"] },
    { "id": 11, "tasks": ["6.2"] },
    { "id": 12, "tasks": ["8.1"] },
    { "id": 13, "tasks": ["8.2"] },
    { "id": 14, "tasks": ["8.3"] },
    { "id": 15, "tasks": ["10.1"] },
    { "id": 16, "tasks": ["10.2"] },
    { "id": 17, "tasks": ["10.3"] },
    { "id": 18, "tasks": ["12.1", "12.3", "12.4", "12.5"] },
    { "id": 19, "tasks": ["12.2"] },
    { "id": 20, "tasks": ["14.1"] },
    { "id": 21, "tasks": ["14.2", "14.3"] },
    { "id": 22, "tasks": ["16.1"] },
    { "id": 23, "tasks": ["16.2", "16.3"] },
    { "id": 24, "tasks": ["16.4", "16.5"] },
    { "id": 25, "tasks": ["16.6", "16.7"] },
    { "id": 26, "tasks": ["18.1"] },
    { "id": 27, "tasks": ["18.2"] },
    { "id": 28, "tasks": ["18.3"] }
  ]
}
```
