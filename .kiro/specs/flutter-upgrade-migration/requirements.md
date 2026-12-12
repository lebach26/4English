# Requirements Document

## Introduction

Tài liệu này đặc tả các yêu cầu cho việc **nâng cấp toàn diện monorepo Flutter (Melos)** gồm 5 module (`app`, `domain`, `data`, `shared`, `resources`) từ Dart `2.18.5` / Flutter `3.7.1` lên **Dart 3** và **Flutter stable mới nhất**, bao gồm nâng cấp tất cả dependencies (kể cả các package breaking lớn: `auto_route`, `freezed`, `objectbox`, `flutter_svg`...), thay thế `dart_code_metrics` đã deprecated, và áp dụng chiến lược **Git branching/merge-forward** (nâng cấp trên `main`, merge xuôi sang các nhánh project phái sinh).

Các yêu cầu được suy ra từ tài liệu thiết kế `design.md` và phải nhất quán với cách tiếp cận **theo từng giai đoạn (phased), tăng dần (incremental), không big-bang**, trong đó mỗi giai đoạn kết thúc bằng một **checkpoint build/test** và là một commit có ý nghĩa.

## Glossary

- **Quy_Trình_Nâng_Cấp**: Toàn bộ tiến trình migration được mô tả trong tài liệu thiết kế, chia thành các giai đoạn (Phase 0–5).
- **Hệ_Thống_Build**: Tập hợp các target makefile (wrap script Melos) gồm `make sync`, `make pub_get`, `make force_build_all`, `make build_all`, `make l10n`, `make analyze`, `make test`, `make test_data`, `make test_shared`, `make build_dev_apk`.
- **Quy_Trình_Git**: Cơ chế quản lý nhánh và merge, gồm nhánh làm việc `upgrade/flutter-latest`, nhánh `main`, và các nhánh project phái sinh.
- **Module**: Một trong 5 package Dart/Flutter của monorepo: `app`, `domain`, `data`, `shared`, `resources`.
- **Checkpoint**: Bộ kiểm tra chuẩn chạy sau mỗi giai đoạn gồm resolve dependencies, regen code, phân tích tĩnh, và test.
- **File_Generated**: Các file sinh tự động: `*.g.dart`, `*.freezed.dart`, `*.gr.dart`, `*.config.dart`, `*.mocks.dart`, và nội dung dưới `generated/`.
- **Major_Breaking_Package**: Package có breaking changes lớn cần migrate riêng (ví dụ `flutter_bloc`, `auto_route`, `freezed`, `objectbox`, `flutter_svg`, `permission_handler`, `infinite_scroll_pagination`).
- **Nhánh_Project**: Nhánh phái sinh được tách từ `main`, phát triển độc lập và không merge ngược về `main`.
- **Baseline**: Số test pass ghi nhận tại Checkpoint của giai đoạn liền trước; với giai đoạn đầu tiên, Baseline là số test pass đo được trước khi bắt đầu Quy_Trình_Nâng_Cấp (Phase 0).
- **Objectbox_Model**: File `data/lib/src/repository/source/database/generated/objectbox-model.json` ánh xạ entity → UID/ID, dùng để bảo toàn schema dữ liệu.

## Requirements

### Requirement 1: Nâng SDK constraint lên Dart 3 đồng nhất trên 5 module

**User Story:** Là một developer, tôi muốn mở Dart 3 trên toàn bộ monorepo, để có thể sử dụng tính năng Dart 3 và tương thích Flutter mới nhất.

#### Acceptance Criteria

1. WHEN Quy_Trình_Nâng_Cấp cập nhật khối `environment.sdk`, THE Quy_Trình_Nâng_Cấp SHALL đặt cùng một constraint Dart 3 có giá trị chuỗi chính xác `">=3.5.0 <4.0.0"` trong toàn bộ 5 file `pubspec.yaml` của các Module `domain`, `data`, `resources`, `shared` và `app`.
2. WHEN khối `environment.sdk` được cập nhật, THE Quy_Trình_Nâng_Cấp SHALL đặt constraint `environment.flutter` có giá trị chuỗi chính xác `">=3.24.0"` trên cùng 5 Module nêu trên trong cùng một commit duy nhất.
3. WHEN Quy_Trình_Nâng_Cấp hoàn tất việc cập nhật, THE Quy_Trình_Nâng_Cấp SHALL xác minh rằng cả 5 file `pubspec.yaml` có giá trị `environment.sdk` giống hệt nhau ở mức ký tự (byte-for-byte) và giá trị `environment.flutter` giống hệt nhau ở mức ký tự.
4. IF một trong 5 file `pubspec.yaml` không tồn tại khối `environment.sdk` hoặc khối `environment.flutter` trước khi cập nhật, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng quy trình nâng cấp, giữ nguyên (rollback) toàn bộ 5 file `pubspec.yaml` về trạng thái trước khi cập nhật, và trả về thông báo lỗi cho biết Module nào thiếu khối cấu hình tương ứng.
5. IF sau khi cập nhật phát hiện giá trị `environment.sdk` hoặc `environment.flutter` không đồng nhất giữa 5 file `pubspec.yaml`, THEN THE Quy_Trình_Nâng_Cấp SHALL không tạo commit và trả về thông báo lỗi cho biết các Module có giá trị khác biệt.

### Requirement 2: Tiếp cận theo từng giai đoạn với commit có ý nghĩa

**User Story:** Là một developer, tôi muốn nâng cấp theo từng giai đoạn riêng biệt, để dễ revert, dễ review và dễ merge-forward.

#### Acceptance Criteria

1. THE Quy_Trình_Nâng_Cấp SHALL ánh xạ công việc vào đúng 5 giai đoạn cố định theo phạm vi: Phase 1 = SDK Dart 3 + Flutter SDK trung gian + toolchain codegen lõi; Phase 2 = bump dependency không/ít breaking; Phase 3 = major breaking package; Phase 4 = thay `dart_code_metrics` + nâng `flutter_lints`; Phase 5 = nâng Flutter latest + dọn dẹp.
2. WHILE một giai đoạn chưa hoàn tất Checkpoint của nó, THE Quy_Trình_Nâng_Cấp SHALL không bắt đầu công việc của giai đoạn kế tiếp.
3. WHEN một giai đoạn hoàn thành, THE Quy_Trình_Nâng_Cấp SHALL tạo đúng một commit cho giai đoạn đó với commit message chứa số hiệu Phase và mô tả phạm vi.
4. WHEN nâng cấp các Major_Breaking_Package trong Phase 3, THE Quy_Trình_Nâng_Cấp SHALL tạo một commit riêng cho mỗi Major_Breaking_Package, mỗi commit chỉ chứa thay đổi của package đó.

### Requirement 3: Checkpoint build/test sau mỗi giai đoạn

**User Story:** Là một developer, tôi muốn xác minh tính đúng đắn sau mỗi giai đoạn, để phát hiện lỗi sớm trước khi sang giai đoạn kế tiếp.

#### Acceptance Criteria

1. WHEN toàn bộ task thuộc một giai đoạn ở trạng thái done, THE Hệ_Thống_Build SHALL chạy Checkpoint theo thứ tự tuần tự `make pub_get` → `make force_build_all` → `make analyze` → `make test`, chỉ chuyển sang bước kế tiếp khi bước trước kết thúc với mã thoát 0.
2. WHEN chạy `make pub_get` tại Checkpoint, THE Hệ_Thống_Build SHALL resolve dependencies trên toàn bộ Module với 0 version conflict và mã thoát 0.
3. WHEN chạy `make force_build_all` tại Checkpoint, THE Hệ_Thống_Build SHALL hoàn tất codegen với mã thoát 0 và không còn File_Generated lỗi thời (stale).
4. WHEN chạy `make analyze` tại Checkpoint, THE Hệ_Thống_Build SHALL trả về 0 error trên mọi Module.
5. WHEN chạy `make test` tại Checkpoint, THE Hệ_Thống_Build SHALL có 0 test failed và số test pass không thấp hơn Baseline.
6. IF một bước trong Checkpoint kết thúc với mã thoát khác 0, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng việc chuyển sang giai đoạn kế tiếp, hiển thị bước thất bại, và giữ nguyên trạng thái giai đoạn hiện tại cho đến khi bước thất bại được khắc phục.

### Requirement 4: Nâng toolchain codegen lõi và gỡ override toolchain (Phase 1)

**User Story:** Là một developer, tôi muốn nâng các công cụ codegen lõi và gỡ các override ghim version cũ, để tương thích Dart 3.

#### Acceptance Criteria

1. WHEN thực hiện Phase 1, THE Quy_Trình_Nâng_Cấp SHALL gỡ bỏ các `dependency_overrides` `analyzer`, `build_resolvers`, và `dart_style` sao cho không còn bất kỳ mục override nào cho ba package này trong mọi Module.
2. WHEN thực hiện Phase 1, THE Quy_Trình_Nâng_Cấp SHALL nâng `build_runner`, `freezed`, `freezed_annotation`, `injectable`, `injectable_generator`, `json_serializable`, `flutter_gen_runner`, và `intl_utils` lên phiên bản ổn định mới nhất có ràng buộc SDK cho phép Dart 3.x và được `make pub_get` resolve không xung đột.
3. IF việc gỡ một override làm `make pub_get` báo version conflict, THEN THE Quy_Trình_Nâng_Cấp SHALL nâng package yêu cầu version cũ và lặp lại `make pub_get` cho đến khi hết xung đột, thay vì giữ lại override.
4. WHERE chưa tồn tại bản tương thích Dart 3 cho một override, THE Quy_Trình_Nâng_Cấp SHALL giữ lại override đó tạm thời và ghi nhận vào tài liệu theo dõi Phase 1 các trường: tên package, version ghim, và lý do.
5. WHEN Phase 1 hoàn tất, THE Hệ_Thống_Build SHALL chạy `make pub_get` và `make build_all` với mã thoát 0 trên mọi Module.

### Requirement 5: Bump các dependency không/ít breaking (Phase 2)

**User Story:** Là một developer, tôi muốn nâng các dependency ít rủi ro trong một giai đoạn riêng, để cô lập tác động.

#### Acceptance Criteria

1. WHEN thực hiện Phase 2, THE Quy_Trình_Nâng_Cấp SHALL nâng các package ít breaking (gồm `dio`, `rxdart`, `connectivity_plus`, `device_info_plus`, `package_info_plus`, `path_provider`, `share_plus`, `cached_network_image`, `image_picker`, `flutter_screenutil`, `decimal`, `url_launcher`, `bloc_test`, `mocktail`) lên phiên bản stable mới nhất tương thích Dart 3 mà `make pub_get` resolve được không có version conflict.
2. IF việc nâng một package gây version conflict, THEN THE Quy_Trình_Nâng_Cấp SHALL nâng package đó lên phiên bản stable cao nhất mà `make pub_get` resolve được và ghi nhận lý do không đạt latest.
3. WHEN `url_launcher` đã được nâng, THE Quy_Trình_Nâng_Cấp SHALL gỡ bỏ override `url_launcher_ios` sao cho `make pub_get` vẫn resolve thành công.
4. WHEN xác nhận `make pub_get` resolve được `sqflite` tương thích mà không cần override, THE Quy_Trình_Nâng_Cấp SHALL gỡ bỏ override `sqflite`.
5. IF việc gỡ một override (`url_launcher_ios` hoặc `sqflite`) làm `make pub_get` tái xuất hiện version conflict, THEN THE Quy_Trình_Nâng_Cấp SHALL khôi phục override đó và ghi nhận package nào yêu cầu giữ lại.

### Requirement 6: Migrate freezed 2 → 3

**User Story:** Là một developer, tôi muốn migrate freezed sang phiên bản 3, để tương thích Dart 3 sealed classes.

#### Acceptance Criteria

1. WHEN nâng `freezed` lên phiên bản 3, THE Quy_Trình_Nâng_Cấp SHALL chuyển mọi khai báo union/sealed class hiện dùng `@freezed` (có nhiều hơn một factory constructor) sang khai báo `sealed class` theo cú pháp bắt buộc của freezed 3, sao cho không còn khai báo union class nào ở cú pháp freezed 2.
2. WHEN toàn bộ khai báo class đã được cập nhật sang cú pháp freezed 3, THE Hệ_Thống_Build SHALL tái tạo tất cả file `*.freezed.dart` ở mọi Module qua lệnh `make force_build_all` và hoàn tất với mã thoát 0, không còn file `*.freezed.dart` nào lỗi thời (stale).
3. IF lệnh `make force_build_all` kết thúc với mã thoát khác 0 hoặc phát sinh lỗi build_runner, THEN THE Hệ_Thống_Build SHALL dừng quy trình và hiển thị thông báo lỗi chỉ rõ Module và file gây lỗi, đồng thời giữ nguyên các file `*.freezed.dart` đã sinh trước đó (không xóa một phần).
4. IF compiler báo lỗi exhaustiveness tại các call site dùng `.when`/`.map`, THEN THE Quy_Trình_Nâng_Cấp SHALL cập nhật các call site đó để xử lý đầy đủ mọi nhánh (subtype) của sealed class, sao cho lệnh `make analyze` hoàn tất với 0 lỗi liên quan đến exhaustiveness.
5. WHEN quá trình migrate hoàn tất, THE Quy_Trình_Nâng_Cấp SHALL bảo đảm `make analyze` báo 0 lỗi và `make test` hoàn tất với 100% test pass trên tất cả Module.

### Requirement 7: Migrate auto_route 6 → 9

**User Story:** Là một developer, tôi muốn migrate auto_route sang phiên bản 9, để hệ thống navigation tiếp tục hoạt động trên Dart 3.

#### Acceptance Criteria

1. WHEN nâng `auto_route`, THE Quy_Trình_Nâng_Cấp SHALL nâng `auto_route` và `auto_route_generator` đồng thời lên cùng major version 9.x (`^9.0.0`).
2. WHEN cập nhật router, THE Quy_Trình_Nâng_Cấp SHALL chuyển khai báo router sang class thật `extends RootStackRouter` với override `defaultRouteType` và getter `routes`.
3. WHEN guards/middleware không còn khớp chữ ký mới, THE Quy_Trình_Nâng_Cấp SHALL cập nhật chữ ký `onNavigation` theo API auto_route 9.
4. WHEN cập nhật khai báo router hoàn tất, THE Hệ_Thống_Build SHALL tái tạo các file `*.gr.dart` qua build_runner mà không có chỉnh sửa thủ công nào trên `*.gr.dart`.
5. IF build_runner tái tạo `*.gr.dart` thất bại (mã thoát khác 0), THEN THE Quy_Trình_Nâng_Cấp SHALL dừng tiến trình, giữ nguyên trạng thái source trước đó, và phát thông báo lỗi chỉ rõ file và nguyên nhân.
6. WHEN migrate auto_route hoàn tất, THE Hệ_Thống_Build SHALL chạy `make analyze` với 0 error liên quan đến navigation.

### Requirement 8: Migrate objectbox dev 2.x → 4.x với bảo toàn dữ liệu

**User Story:** Là một developer, tôi muốn nâng objectbox lên 4.x mà không mất dữ liệu người dùng, để giữ tương thích schema.

#### Acceptance Criteria

1. WHEN bắt đầu nâng objectbox, THE Quy_Trình_Nâng_Cấp SHALL backup Objectbox_Model và xác minh nội dung bản backup khớp byte-for-byte với file gốc trước khi thay đổi.
2. IF việc tạo backup Objectbox_Model thất bại, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng tiến trình nâng objectbox và giữ nguyên trạng thái hiện tại.
3. WHEN nâng objectbox, THE Quy_Trình_Nâng_Cấp SHALL nâng `objectbox`, `objectbox_flutter_libs`, và `objectbox_generator` lên cùng phiên bản 4.x có major.minor.patch giống hệt nhau.
4. WHEN tái tạo binding objectbox, THE Quy_Trình_Nâng_Cấp SHALL giữ nguyên 100% các UID entity/property trong Objectbox_Model (không thêm, không xóa, không đổi UID so với bản backup).
5. IF objectbox báo lỗi schema khi mở database, THEN THE Quy_Trình_Nâng_Cấp SHALL khôi phục Objectbox_Model từ backup, giữ nguyên UID, và phát thông báo lỗi chỉ rõ entity/property gây lỗi.
6. WHEN objectbox đã nâng xong, THE Hệ_Thống_Build SHALL chạy `make test_data` và toàn bộ test đọc/ghi database phải pass với 0 failure.

### Requirement 9: Migrate flutter_svg 1.x → 2.x

**User Story:** Là một developer, tôi muốn migrate flutter_svg sang 2.x, để API hiển thị SVG tương thích phiên bản mới.

#### Acceptance Criteria

1. WHEN nâng `flutter_svg` lên 2.x, THE Quy_Trình_Nâng_Cấp SHALL thay tham số `color` bằng `colorFilter` ở 100% lời gọi `SvgPicture.asset`, `SvgPicture.network`, và `SvgPicture.string`, sao cho không còn lời gọi nào dùng tham số `color`.
2. WHEN `flutter_svg` đã nâng, THE Hệ_Thống_Build SHALL tái tạo code tích hợp `flutter_gen` tương thích flutter_svg 2.x với 0 lỗi codegen.
3. WHEN migrate flutter_svg hoàn tất, THE Hệ_Thống_Build SHALL chạy `make analyze` với 0 error và 0 cảnh báo deprecated liên quan đến tham số `color`.
4. WHEN migrate flutter_svg hoàn tất, THE Hệ_Thống_Build SHALL biên dịch thành công ở cả hai flavor `develop` và `production`.
5. IF việc sinh lại code `flutter_gen` thất bại, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng tiến trình, phát thông báo lỗi, và giữ nguyên code cũ.

### Requirement 10: Migrate các major breaking package còn lại

**User Story:** Là một developer, tôi muốn migrate các major breaking package còn lại, để toàn bộ dependency tương thích Dart 3 / Flutter mới.

#### Acceptance Criteria

1. WHEN nâng `flutter_bloc` lên phiên bản 9.x, THE Quy_Trình_Nâng_Cấp SHALL đồng bộ `bloc_test` lên phiên bản tương thích mà `make pub_get` resolve được không xung đột.
2. WHEN `flutter_bloc` và `bloc_test` đã được nâng, THE Hệ_Thống_Build SHALL chạy `make test_shared` với 0 failure để xác nhận `BaseBloc` còn hoạt động.
3. WHEN nâng `permission_handler` lên phiên bản 11.x, THE Quy*Trình_Nâng_Cấp SHALL cập nhật các macro `PERMISSION*`trong phần`post_install`của`app/ios/Podfile`cho các permission được khai báo trong`app/ios/Runner/Info.plist`.
4. WHEN nâng `infinite_scroll_pagination` lên 4.x, THE Quy_Trình_Nâng_Cấp SHALL cập nhật các call site dùng `PagedChildBuilderDelegate` theo API mới.
5. WHEN nâng `get_it` lên phiên bản 8.x, THE Quy_Trình_Nâng_Cấp SHALL tái tạo DI config và cập nhật nơi đăng ký thủ công nếu signature thay đổi.
6. IF việc nâng một package làm `make pub_get`, `make analyze`, hoặc `make build_all` báo lỗi, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng tiến trình của package đó, giữ nguyên trạng thái trước đó, và phát thông báo lỗi chỉ rõ package và nguyên nhân.

### Requirement 11: Thay thế dart_code_metrics đã deprecated (Phase 4)

**User Story:** Là một developer, tôi muốn loại bỏ dart_code_metrics đã deprecated, để duy trì kiểm tra chất lượng code bằng giải pháp được hỗ trợ.

#### Acceptance Criteria

1. WHEN thực hiện Phase 4, THE Quy_Trình_Nâng_Cấp SHALL gỡ `dart_code_metrics` khỏi `dev_dependencies` của cả 5 Module (`app`, `domain`, `data`, `shared`, `resources`) sao cho không còn khai báo `dart_code_metrics` nào trong các file `pubspec.yaml`.
2. WHEN thực hiện Phase 4, THE Quy_Trình_Nâng_Cấp SHALL nâng `flutter_lints` lên phiên bản 5.x giống nhau trên cả 5 Module.
3. WHEN `dart_code_metrics` bị gỡ, THE Quy_Trình_Nâng_Cấp SHALL cập nhật `melos.yaml` và `makefile` để loại bỏ hoặc thay thế các script `metrics`, `check_unused_files`, và `check_unused_l10n`, sao cho không còn tham chiếu `dart_code_metrics` nào trong hai file này.
4. WHEN cập nhật `analysis_options.yaml`, THE Quy_Trình_Nâng_Cấp SHALL loại bỏ phần cấu hình `dart_code_metrics` và loại trừ File_Generated khỏi phạm vi phân tích tĩnh.
5. WHEN Phase 4 hoàn tất, THE Hệ_Thống_Build SHALL chạy `make analyze` với 0 error trên cả 5 Module.
6. IF `make analyze` báo error sau khi gỡ `dart_code_metrics` và nâng `flutter_lints`, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng tiến trình, báo Module và error gặp phải, và giữ nguyên trạng thái trước đó cho đến khi khắc phục.

### Requirement 12: Nâng Flutter qua các mốc trung gian (stepped upgrade)

**User Story:** Là một developer, tôi muốn nâng Flutter qua các mốc ổn định trung gian, để cô lập breaking changes thay vì gộp tất cả.

#### Acceptance Criteria

1. WHEN nâng Flutter SDK, THE Quy_Trình_Nâng_Cấp SHALL nâng tuần tự qua các phiên bản stable trung gian theo thứ tự minor version tăng dần trước khi đạt bản stable mới nhất, không nhảy thẳng từ phiên bản hiện tại tới latest.
2. WHEN đạt mỗi mốc Flutter trung gian, THE Hệ_Thống_Build SHALL chạy `make pub_get`, `make force_build_all`, và `make analyze`.
3. WHEN đạt mỗi mốc Flutter trung gian, THE Quy_Trình_Nâng_Cấp SHALL sửa các deprecation cho đến khi `make analyze` trả về 0 error và 0 cảnh báo deprecation trước khi commit mốc đó.
4. IF một lệnh build/analyze tại một mốc kết thúc với mã thoát khác 0, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng, không chuyển sang mốc kế tiếp, và giữ nguyên trạng thái source cho đến khi khắc phục.
5. WHERE FVM được sử dụng, THE Quy_Trình_Nâng_Cấp SHALL thêm file cấu hình pin version Flutter (`.fvmrc`/`fvm_config.json`) vào repo với giá trị version bằng đúng mốc Flutter trung gian đang đạt tới.

### Requirement 13: Cập nhật native build Android & iOS

**User Story:** Là một developer, tôi muốn cập nhật cấu hình native theo Flutter mới, để app build được trên Android và iOS.

#### Acceptance Criteria

1. WHEN nâng Flutter yêu cầu toolchain Android mới, THE Quy_Trình_Nâng_Cấp SHALL cập nhật `gradle-wrapper.properties`, `android/build.gradle`, `android/settings.gradle`, và `app/build.gradle` gồm `compileSdk`, `minSdk`, `targetSdk`, phiên bản AGP, phiên bản Gradle, và JDK 17, đảm bảo `compileSdk` ≥ `targetSdk` ≥ `minSdk`.
2. WHEN plugin mới yêu cầu deployment target iOS cao hơn giá trị `platform :ios` hiện tại, THE Quy_Trình_Nâng_Cấp SHALL cập nhật `platform :ios` trong `app/ios/Podfile` rồi chạy tuần tự `pod repo update` và `pod install`.
3. IF `pod install` hoặc `pod repo update` thất bại, THEN THE Quy_Trình_Nâng_Cấp SHALL dừng tiến trình, giữ nguyên trạng thái `Podfile`/`Podfile.lock`, và chỉ rõ bước thất bại.
4. WHEN cấu hình native đã cập nhật, THE Hệ_Thống_Build SHALL chạy `make build_dev_apk` kết thúc với mã thoát 0 và tạo ra file APK cho flavor `develop`.
5. IF `make build_dev_apk` thất bại, THEN THE Quy_Trình_Nâng_Cấp SHALL báo mục cấu hình native gây lỗi và không tạo ra APK.

### Requirement 14: Chiến lược Git nâng cấp trên main và merge-forward

**User Story:** Là một maintainer, tôi muốn nâng cấp trên `main` rồi merge xuôi sang các Nhánh_Project, để đồng bộ nâng cấp mà không merge ngược.

#### Acceptance Criteria

1. WHEN bắt đầu Quy_Trình_Nâng_Cấp, THE Quy_Trình_Git SHALL tạo nhánh làm việc `upgrade/flutter-latest` tách từ HEAD hiện tại của `main`, không commit trực tiếp lên `main`.
2. WHEN toàn bộ Checkpoint của Phase 1–5 đã pass, THE Quy_Trình_Git SHALL merge `upgrade/flutter-latest` vào `main` bằng merge commit (không squash, không fast-forward).
3. IF bất kỳ bước Checkpoint nào chưa pass, THEN THE Quy_Trình_Git SHALL không merge `upgrade/flutter-latest` vào `main`.
4. WHEN merge-forward sang một Nhánh_Project, THE Quy_Trình_Git SHALL merge từ `main` vào Nhánh_Project và không merge Nhánh_Project ngược về `main`.
5. WHEN một Nhánh_Project đã merge từ `main`, THE Hệ_Thống_Build SHALL chạy `make sync`, `make analyze` (0 error trên mọi Module), và `make test` (số test pass không thấp hơn Baseline) và tất cả phải pass.
6. IF một trong `make sync`, `make analyze`, hoặc `make test` trên Nhánh_Project không pass, THEN THE Quy_Trình_Git SHALL coi merge-forward là chưa hoàn tất cho đến khi cả ba lệnh pass.

### Requirement 15: Xử lý conflict khi merge-forward

**User Story:** Là một maintainer, tôi muốn xử lý conflict nhất quán khi merge-forward, để tránh hỏng dependency và mất dữ liệu.

#### Acceptance Criteria

1. WHEN conflict xảy ra ở một trong 5 file `pubspec.yaml` của Module, THE Quy_Trình_Git SHALL lấy version từ `main` cho package được nâng cấp và giữ lại các entry dependency chỉ tồn tại trên Nhánh_Project, sao cho không còn conflict marker nào.
2. WHEN conflict xảy ra ở File_Generated, THE Quy_Trình_Git SHALL tái tạo File_Generated qua `make force_build_all` và `make l10n` thay vì resolve thủ công, sao cho không còn conflict marker nào sau khi tái tạo.
3. WHEN conflict xảy ra ở Objectbox_Model, THE Quy_Trình_Git SHALL hợp nhất thủ công giữ tất cả UID entity/property từ cả hai phía (không xóa, không đổi UID).
4. IF cùng một entity/property có UID khác nhau ở hai phía của Objectbox_Model, THEN THE Quy_Trình_Git SHALL giữ UID từ `main`.
5. WHEN Objectbox_Model đã được hợp nhất, THE Hệ_Thống_Build SHALL chạy `make test_data` pass trước khi commit kết quả merge.
6. WHEN merge-forward đưa các override cũ vào Nhánh_Project, THE Quy_Trình_Git SHALL xóa các override đã bị gỡ ở `main` (`analyzer`, `build_resolvers`, `dart_style`, `sqflite`, `url_launcher_ios`) trong khi giữ các override chỉ tồn tại trên Nhánh_Project còn cần.
7. IF sau khi resolve `pubspec.yaml` mà `make pub_get` vẫn báo version conflict, THEN THE Quy_Trình_Git SHALL dừng merge-forward và không commit cho đến khi resolve xong.

### Requirement 16: Không sửa tay file generated

**User Story:** Là một developer, tôi muốn mọi file generated luôn tái tạo được từ source, để tránh sai lệch và lỗi khó truy vết.

#### Acceptance Criteria

1. THE Quy_Trình_Nâng_Cấp SHALL tái tạo mọi File_Generated từ source qua `make force_build_all` (và `make l10n` cho l10n) thay vì chỉnh sửa thủ công.
2. WHEN chạy `make force_build_all` hai lần liên tiếp, THE Hệ_Thống_Build SHALL tạo ra File_Generated giống hệt theo từng byte, sao cho `git diff` trên phạm vi File_Generated sau lần build thứ hai trả về 0 dòng thay đổi.
3. IF phát hiện File_Generated bị chỉnh sửa thủ công, THEN THE Quy_Trình_Nâng_Cấp SHALL tái tạo lại file đó từ source để loại bỏ thay đổi thủ công.
4. WHEN tạo commit chứa File_Generated, THE Quy_Trình_Nâng_Cấp SHALL chỉ commit nội dung File_Generated sinh ra từ build_runner/l10n, không kèm sửa đổi thủ công.

### Requirement 17: Cập nhật tài liệu steering sau nâng cấp (Phase 5)

**User Story:** Là một developer, tôi muốn tài liệu steering phản ánh stack mới sau nâng cấp, để các thành viên có thông tin chính xác.

#### Acceptance Criteria

1. WHEN tất cả Checkpoint của Phase 1–4 đã pass và Quy_Trình_Nâng_Cấp bước vào Phase 5, THE Quy_Trình_Nâng_Cấp SHALL cập nhật `.kiro/steering/tech.md`.
2. WHEN cập nhật `.kiro/steering/tech.md`, THE Quy_Trình_Nâng_Cấp SHALL đặt giá trị Dart SDK, Flutter version, và Melos version khớp với giá trị tương ứng trong các file `pubspec.yaml`/`melos.yaml` sau nâng cấp.
3. WHEN cập nhật `.kiro/steering/tech.md`, THE Quy_Trình_Nâng_Cấp SHALL thay thông tin `dart_code_metrics` bằng giải pháp lint/metrics thay thế và cập nhật bảng "Key Libraries" với các version mới khớp `pubspec.yaml`.
4. IF một giá trị version trong `.kiro/steering/tech.md` không khớp với giá trị trong `pubspec.yaml`/`melos.yaml` sau cập nhật, THEN THE Quy_Trình_Nâng_Cấp SHALL coi việc cập nhật steering là chưa hoàn tất và sửa cho khớp.
