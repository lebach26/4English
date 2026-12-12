# Tài liệu Thiết kế: Nâng cấp Dart, Flutter & Dependencies (flutter-upgrade-migration)

## Overview

Tài liệu này mô tả kế hoạch nâng cấp toàn diện monorepo Flutter (Melos, 5 module: `app`, `domain`, `data`, `shared`, `resources`) từ Dart `2.18.5` / Flutter `3.7.1` lên Dart 3 và Flutter mới nhất, đồng thời nâng cấp tất cả dependencies (bao gồm các package có breaking changes lớn: `auto_route`, `freezed`, `objectbox`, `flutter_svg`...) và thay thế `dart_code_metrics` đã deprecated.

Cách tiếp cận là **theo từng giai đoạn (phased) và tăng dần (incremental)**, KHÔNG big-bang. Mỗi giai đoạn kết thúc bằng một **checkpoint build/test** sử dụng các target makefile sẵn có (`make sync`, `make pub_get`, `make force_build_all`, `make analyze`, `make test`). Mỗi giai đoạn là một commit riêng để dễ revert và dễ merge.

Một yêu cầu cốt lõi: việc nâng cấp được thực hiện trên nhánh `main` sao cho có thể **merge xuôi (merge-forward)** từ `main` vào các nhánh project phái sinh (được tách từ `main` và không bao giờ merge ngược lại). Vì vậy tài liệu bao gồm một phần **Chiến lược Git branching/merge** chi tiết với hướng dẫn xử lý conflict cho các file `pubspec.yaml` đa module và các file generated.

> Quy ước: Dự án dùng Dart/Flutter nên toàn bộ ví dụ dùng cú pháp Dart, YAML và shell thực tế (không dùng pseudocode).

---

# PHẦN A — HIGH-LEVEL DESIGN

## Architecture

### A.1. Kiến trúc tổng thể của quá trình nâng cấp

```mermaid
graph TD
    P0[Phase 0: Chuẩn bị & Baseline] --> P1[Phase 1: Dart 3 + Flutter SDK + Toolchain codegen lõi]
    P1 --> P2[Phase 2: Bump dependencies không breaking]
    P2 --> P3[Phase 3: Major breaking packages - từng package một]
    P3 --> P4[Phase 4: Thay dart_code_metrics + nâng flutter_lints]
    P4 --> P5[Phase 5: Dọn dẹp & hoàn tất]

    P1 -. checkpoint .-> CP1[make sync / analyze / test]
    P2 -. checkpoint .-> CP2[make pub_get / force_build_all / analyze / test]
    P3 -. checkpoint .-> CP3[checkpoint sau MỖI package]
    P4 -. checkpoint .-> CP4[make analyze / test]
```

Nguyên tắc xuyên suốt:

1. **Một giai đoạn = một (hoặc vài) commit có ý nghĩa**, để merge-forward có thể chọn lọc và revert dễ dàng.
2. **Checkpoint bắt buộc** sau mỗi giai đoạn: phải build_runner chạy được, `flutter analyze` sạch (hoặc chỉ còn cảnh báo đã biết), test pass.
3. **Đồng bộ SDK constraint trên cả 5 module** trong cùng một commit (vì Melos bootstrap resolve chung).
4. **Major breaking packages tách riêng từng package một** — không gộp `auto_route` + `objectbox` + `flutter_svg` vào một commit.
5. **File generated được build lại, không sửa tay** (`*.g.dart`, `*.freezed.dart`, `*.gr.dart`, `*.config.dart`, `*.mocks.dart`, `generated/`).

## A.2. Sơ đồ luồng làm việc mỗi giai đoạn (per-phase workflow)

```mermaid
sequenceDiagram
    participant Dev as Developer
    participant Repo as main branch
    participant CI as Build/Test (makefile)

    Dev->>Repo: Sửa pubspec.yaml (module liên quan)
    Dev->>CI: make pub_get (melos bootstrap)
    CI-->>Dev: Resolve thành công? (nếu lỗi: điều chỉnh version/override)
    Dev->>CI: make force_build_all (regen code)
    CI-->>Dev: Codegen OK?
    Dev->>Dev: Sửa breaking changes thủ công theo guide
    Dev->>CI: make analyze
    CI-->>Dev: Analyze sạch?
    Dev->>CI: make test
    CI-->>Dev: Test pass?
    Dev->>Repo: git commit (1 phase = 1 commit có nghĩa)
```

## A.3. Chiến lược nâng cấp Flutter qua các phiên bản trung gian (stepped upgrade)

Nhảy thẳng từ Flutter 3.7.1 lên bản mới nhất sẽ gộp quá nhiều breaking changes (đặc biệt Material 3 default, `WillPopScope` → `PopScope`, `Color.value`/`withOpacity` deprecations, Gradle/AGP/Kotlin bumps cho Android, deployment target iOS). Đề xuất **step qua các mốc ổn định** để cô lập lỗi:

```mermaid
graph LR
    A[3.7.1<br/>Dart 2.18] --> B[3.10.x / 3.13.x<br/>Dart 3.0/3.1<br/>Dart 3 migration]
    B --> C[3.19.x / 3.22.x<br/>Dart 3.3/3.4<br/>Material3, PopScope]
    C --> D[3.24.x / 3.27.x<br/>Dart 3.5/3.6]
    D --> E[Latest stable<br/>Dart 3.x mới nhất]
```

Tại mỗi mốc Flutter trung gian: chạy `flutter upgrade` (hoặc dùng FVM để pin version), `make pub_get`, `make force_build_all`, `make analyze`, fix các deprecation, commit. Mốc quan trọng nhất là **B (bước vào Dart 3)** vì kéo theo nhiều thay đổi nhất.

> Khuyến nghị dùng **FVM (Flutter Version Management)** để pin chính xác version Flutter trên `main` và trên các nhánh project, tránh tình trạng "máy mình build được, máy khác không". Thêm file `.fvmrc`/`fvm_config.json` vào repo.

## A.4. Bản đồ rủi ro (Risk Map)

| Vùng rủi ro                                                       | Mức độ     | Nguyên nhân                                                                               | Giảm thiểu                                                                      |
| ----------------------------------------------------------------- | ---------- | ----------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| Dart 3 type system (sound null safety strict, `class modifiers`)  | Cao        | Một số package cũ chưa hỗ trợ Dart 3                                                      | Bump toolchain codegen trước; thay package không tương thích                    |
| `objectbox` ^2.1.1-dev.2 → 4.x                                    | Rất cao    | Đang dùng bản DEV, breaking lớn về API & generated binding, cần regen model + native libs | Tách commit riêng; backup file `objectbox-model.json`; test DB read/write kỹ    |
| `auto_route` 6 → 9/10                                             | Rất cao    | Thay đổi annotation, cách khai báo router, generated `.gr.dart`                           | Migrate theo guide v6→v9 từng bước; regen; test toàn bộ navigation              |
| `freezed` 2 → 3                                                   | Cao        | Yêu cầu `sealed`/`abstract` class, Dart 3 patterns                                        | Sửa khai báo class; regen `.freezed.dart`                                       |
| `dependency_overrides` (analyzer, build_resolvers, dart_style...) | Cao        | Override ghim version cũ sẽ chặn nâng cấp toolchain                                       | Gỡ override theo thứ tự ở Phase 1; chỉ giữ lại khi thực sự cần                  |
| `flutter_svg` 1.x → 2.x                                           | Trung bình | API `SvgPicture` thay đổi, bỏ `color` → `colorFilter`                                     | Sửa call site; kiểm tra UI                                                      |
| `flutter_gen` + `intl_utils` codegen                              | Trung bình | Tương thích analyzer/build version                                                        | Nâng cùng nhóm toolchain Phase 1                                                |
| Android Gradle/AGP/Kotlin                                         | Trung bình | Flutter mới yêu cầu AGP/Gradle/JDK mới                                                    | Cập nhật `android/build.gradle`, `gradle-wrapper.properties`, `settings.gradle` |
| iOS deployment target & pods                                      | Trung bình | Plugin mới yêu cầu iOS 12/13+                                                             | Cập nhật Podfile platform, `pod repo update`                                    |
| Conflict khi merge-forward vào nhánh project                      | Cao        | Mỗi project sửa pubspec & có code riêng                                                   | Phần A.5 (chiến lược merge)                                                     |
| `permission_handler` 10 → 11                                      | Trung bình | Cấu hình iOS macro & enum permission                                                      | Kiểm tra Podfile macros                                                         |
| `get_it` 7 → 8 / `injectable`                                     | Thấp-TB    | Thay đổi signature đăng ký                                                                | Regen DI; sửa nơi đăng ký thủ công                                              |

## A.5. Chiến lược Git Branching & Merge-Forward (YÊU CẦU CỐT LÕI)

### A.5.1. Mô hình nhánh hiện tại

```mermaid
gitGraph
    commit id: "main base"
    branch projectA
    checkout projectA
    commit id: "A1"
    commit id: "A2"
    checkout main
    branch projectB
    checkout projectB
    commit id: "B1"
```

- `main` giữ codebase base/starter.
- Mỗi project (A, B, ...) là một nhánh tách từ `main`, phát triển riêng, **không merge ngược về `main`**.
- Mục tiêu: nâng cấp trên `main`, rồi **merge xuôi `main` → từng nhánh project**.

### A.5.2. Thực hiện nâng cấp trên `main`

```mermaid
gitGraph
    commit id: "main base"
    branch upgrade/flutter-latest
    checkout upgrade/flutter-latest
    commit id: "P1 Dart3+SDK"
    commit id: "P2 non-breaking"
    commit id: "P3a auto_route"
    commit id: "P3b objectbox"
    commit id: "P4 lints"
    checkout main
    merge upgrade/flutter-latest id: "merge upgrade"
```

Quy trình:

1. Tạo nhánh làm việc `upgrade/flutter-latest` tách từ `main` (KHÔNG commit trực tiếp lên `main`).
2. Thực hiện Phase 1 → 5, **mỗi phase một commit có nghĩa** (commit message rõ ràng, ví dụ `chore(upgrade): phase 1 - migrate to Dart 3 + Flutter 3.x`).
3. Sau khi tất cả checkpoint pass, tạo PR `upgrade/flutter-latest` → `main`, review, rồi merge (khuyến nghị **merge commit**, không squash, để các nhánh project có thể cherry-pick/merge theo từng phase nếu cần).

### A.5.3. Merge-forward `main` → nhánh project

Với mỗi nhánh project (ví dụ `projectA`):

```bash
git checkout projectA
git pull origin projectA
git merge origin/main   # hoặc: git merge upgrade/flutter-latest theo từng phase
```

Sau merge, **luôn chạy lại pipeline tái tạo** thay vì cố merge file generated:

```bash
make pub_get          # bootstrap lại với pubspec đã merge
make sync             # bootstrap + l10n + force build_runner toàn bộ
make analyze
make test
```

### A.5.4. Hướng dẫn xử lý conflict

**(a) Conflict ở `pubspec.yaml` đa module**

Đây là nơi conflict nhiều nhất vì cả `main` (đổi version) lẫn nhánh project (thêm dependency riêng) đều sửa.

- Nguyên tắc: **lấy version từ `main`** cho các package được nâng cấp; **giữ dependency riêng** của project.
- Giải quyết thủ công từng block conflict trong 5 file: `app/`, `domain/`, `data/`, `shared/`, `resources/pubspec.yaml`.
- Đặc biệt chú ý khối `environment.sdk` (phải lấy của `main` = Dart 3 constraint) và khối `dependency_overrides` (xem A.5.5).
- Sau khi resolve: chạy `make pub_get` để đảm bảo resolve được; nếu fail, đọc lỗi version solving và điều chỉnh.

Ví dụ resolve một conflict điển hình:

```yaml
# <<<<<<< HEAD (projectA)
#   auto_route: 6.0.3
#   my_project_specific_pkg: ^1.2.0
# =======
#   auto_route: ^9.2.0
# >>>>>>> main
# => Kết quả resolve:
auto_route: ^9.2.0 # lấy từ main
my_project_specific_pkg: ^1.2.0 # giữ của project
```

**(b) Conflict ở file generated**

KHÔNG resolve thủ công file generated. Thay vào đó:

```bash
# Chấp nhận một bên bất kỳ rồi tái tạo lại toàn bộ
git checkout --theirs **/*.g.dart **/*.freezed.dart **/*.gr.dart **/*.config.dart **/*.mocks.dart
make force_build_all
make l10n
```

Khuyến nghị: thêm các file generated vào `.gitattributes` với `merge=union` hoặc đánh dấu để giảm noise, ví dụ:

```gitattributes
# .gitattributes
*.g.dart        linguist-generated=true
*.freezed.dart  linguist-generated=true
*.gr.dart       linguist-generated=true
*.config.dart   linguist-generated=true
```

> Lưu ý: nếu dự án hiện đang **commit** file generated, cân nhắc tiếp tục commit để CI build nhanh, nhưng luôn regen sau merge. Nếu dự án **gitignore** file generated thì conflict loại này không xảy ra.

**(c) Conflict ở `objectbox-model.json`**

File này map entity → ID/UID, không được tái tạo tuỳ tiện (mất mapping = mất dữ liệu cũ). Khi conflict:

- Hợp nhất thủ công, giữ tất cả entity/property UID từ cả hai phía (objectbox dùng UID để giữ tương thích schema).
- Sau merge chạy `make force_build_data` và kiểm tra objectbox không báo lỗi schema.

**(d) Conflict ở `melos.yaml` / `makefile` / `analysis_options.yaml`**

Thường lấy theo `main` (vì Phase 4 thay đổi script metrics/lint), trừ khi project có script riêng cần giữ.

### A.5.5. Lưu ý về `dependency_overrides` khi merge-forward

`main` sau nâng cấp sẽ **gỡ bỏ** phần lớn `dependency_overrides`. Khi merge vào project:

- Nếu project tự thêm override riêng → giữ lại nếu vẫn cần.
- Các override cũ (`analyzer: 5.13.0`, `build_resolvers: 2.0.9`, `dart_style: 2.2.5`, `sqflite: 2.3.2`, `url_launcher_ios: 6.3.1`) phải bị xóa theo `main`, nếu không sẽ ghim toolchain cũ và phá Dart 3.

---

# PHẦN B — LOW-LEVEL DESIGN

## Components and Interfaces

Trong bối cảnh migration này, "components" là các nhóm cấu phần chịu tác động và "interfaces" là các điểm tích hợp giữa chúng:

| Component                                           | Vai trò trong migration                       | Giao diện/điểm tích hợp                                                                                |
| --------------------------------------------------- | --------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| 5 module pubspec (app/domain/data/shared/resources) | Khai báo SDK constraint + dependency versions | `environment.sdk`, `dependencies`, `dev_dependencies`, `dependency_overrides`                          |
| Melos workspace (`melos.yaml`)                      | Bootstrap + chạy script đa module             | `melos bootstrap`, scripts `build_*`, `analyze`, `test`, `metrics`                                     |
| Makefile                                            | Điểm vào lệnh (wrap Melos)                    | `make sync/pub_get/force_build_all/analyze/test`                                                       |
| Toolchain codegen                                   | Sinh `.g/.freezed/.gr/.config/.dart`          | `build_runner`, `freezed`, `injectable_generator`, `auto_route_generator`, `flutter_gen`, `intl_utils` |
| Native build (Android/iOS)                          | Build nhị phân                                | Gradle/AGP/Kotlin, Podfile/CocoaPods                                                                   |
| Git layer                                           | Nâng cấp trên `main` + merge-forward          | branch `upgrade/flutter-latest`, `.gitattributes`, conflict resolution                                 |

### B.0. Phân rã giai đoạn (mỗi giai đoạn là một component thực thi)

- **Phase 1:** SDK + Flutter + toolchain codegen lõi.
- **Phase 2:** Bump dependencies không breaking.
- **Phase 3:** Major breaking packages, từng package một.
- **Phase 4:** Thay `dart_code_metrics` + nâng `flutter_lints`.
- **Phase 5:** Nâng Flutter lên latest + dọn dẹp.

## Data Models

"Data models" của migration là các bảng ánh xạ version và cấu hình thay đổi.

### B.1. Bảng ánh xạ version theo từng package (per-package version mapping)

> Cột "Mục tiêu" là gợi ý phiên bản latest theo thời điểm thiết kế; trong lúc thực thi cần chạy `flutter pub outdated` / kiểm tra pub.dev để xác nhận con số chính xác và tương thích với SDK đã chọn. Dùng caret (`^`) cho các package ổn định để cho phép patch.

### B.1.1. SDK & môi trường (tất cả module)

| Mục                 | Hiện tại            | Mục tiêu                                 | Ghi chú                                                                                  |
| ------------------- | ------------------- | ---------------------------------------- | ---------------------------------------------------------------------------------------- |
| Dart SDK constraint | `">=2.17.0 <3.0.0"` | `">=3.5.0 <4.0.0"` (theo Flutter latest) | Mở Dart 3 — thay đổi cốt lõi Phase 1                                                     |
| Flutter SDK         | `3.7.1`             | latest stable (step qua trung gian)      | Xem A.3                                                                                  |
| Melos               | `2.8.0`             | `^6.x`                                   | Melos 3+ đổi cách config (hỗ trợ `pubspec.yaml` workspace); kiểm tra `melos.yaml` syntax |

### B.1.2. Toolchain codegen lõi (Phase 1)

| Package                      | Hiện tại           | Mục tiêu                                 | Breaking                 |
| ---------------------------- | ------------------ | ---------------------------------------- | ------------------------ |
| `analyzer` (override)        | `5.13.0`           | gỡ override (để pub resolve ~`^6.x/7.x`) | Gỡ override              |
| `build_resolvers` (override) | `2.0.9`            | gỡ override                              | Gỡ override              |
| `dart_style` (override)      | `2.2.5`            | gỡ override                              | Gỡ override              |
| `build_runner`               | `2.4.6`            | `^2.4.13+`                               | Tương thích analyzer mới |
| `freezed`                    | `2.1.1`            | `^3.x`                                   | Có (v2→v3, xem B.3.2)    |
| `freezed_annotation`         | `2.1.0` / `^2.4.1` | `^3.x`                                   | Đồng bộ với freezed 3    |
| `json_serializable`          | `^6.7.1`           | `^6.8.x+`                                | Nhẹ                      |
| `json_annotation`            | `^4.8.1`           | `^4.9.x`                                 | Nhẹ                      |
| `injectable`                 | `2.1.2` / `^2.1.2` | `^2.5.x`                                 | Nhẹ-TB (xem B.3.4)       |
| `injectable_generator`       | `2.1.6` / `^2.1.6` | `^2.6.x`                                 | Đồng bộ injectable       |
| `flutter_gen_runner`         | `4.1.6`            | `^5.x`                                   | API config có thể đổi    |
| `intl_utils`                 | `2.8.2`            | `^2.8.x+`                                | Tương thích intl         |
| `intl`                       | `^0.18.0`          | `^0.19.x` (theo Flutter)                 | Flutter pin intl         |

### B.1.3. Dependency bump không/ít breaking (Phase 2)

| Package                 | Hiện tại             | Mục tiêu        | Ghi chú                        |
| ----------------------- | -------------------- | --------------- | ------------------------------ |
| `dio`                   | `^5.3.0`             | `^5.7.x`        | Ít breaking                    |
| `get_it`                | `7.6.0` / `^7.6.0`   | `^8.x`          | Xem B.3.4                      |
| `rxdart`                | `0.27.7` / `^0.27.7` | `^0.28.x`       | Đổi vài API stream nhỏ         |
| `connectivity_plus`     | `6.0.3`              | `^6.x` latest   | OK                             |
| `device_info_plus`      | `^9.0.2`             | `^11.x`         | Kiểm tra field đổi tên         |
| `package_info_plus`     | `4.2.0` / `^4.0.2`   | `^8.x`          | Đồng bộ 2 nơi                  |
| `path_provider`         | `^2.0.15`            | `^2.1.x`        | OK                             |
| `share_plus`            | `7.2.2`              | `^10.x`         | API `Share.share` có đổi       |
| `flutter_cache_manager` | `^3.3.1`             | `^3.4.x`        | OK                             |
| `cached_network_image`  | `^3.3.1`             | `^3.4.x`        | OK                             |
| `webview_flutter`       | `4.5.0`              | `^4.x` latest   | OK                             |
| `image_picker`          | `^1.0.7`             | `^1.1.x`        | OK                             |
| `flutter_screenutil`    | `^5.6.1`             | `^5.9.x`        | OK                             |
| `flutter_dotenv`        | `^5.0.2`             | `^5.1.x`        | OK                             |
| `decimal`               | `^2.3.3`             | `^3.x`          | Kiểm tra API                   |
| `url_launcher`          | `6.3.0`              | `^6.3.x`        | Gỡ override `url_launcher_ios` |
| `timezone`              | `^0.9.2`             | `^0.9.x/0.10.x` | OK                             |
| `bloc_test`             | `9.0.3`              | `^10.x`         | Đồng bộ flutter_bloc 9         |
| `mocktail`              | `0.3.0`              | `^1.x`          | API ổn định hơn                |

### B.1.4. Major breaking — từng package một (Phase 3)

| Package                      | Hiện tại       | Mục tiêu           | Mức breaking | Mục migration                       |
| ---------------------------- | -------------- | ------------------ | ------------ | ----------------------------------- |
| `flutter_bloc`               | `8.0.1`        | `^9.x`             | TB           | B.3.1                               |
| `auto_route`                 | `6.0.3`        | `^9.x` (hoặc 10.x) | Rất cao      | B.3.3                               |
| `auto_route_generator`       | `6.0.1`        | đồng bộ auto_route | Rất cao      | B.3.3                               |
| `freezed`                    | `2.1.1`        | `^3.x`             | Cao          | B.3.2                               |
| `objectbox`                  | `^2.1.1-dev.2` | `^4.x`             | Rất cao      | B.3.5                               |
| `objectbox_flutter_libs`     | `^2.1.1-dev.2` | `^4.x`             | Rất cao      | B.3.5                               |
| `objectbox_generator`        | `^2.1.1-dev.2` | `^4.x`             | Rất cao      | B.3.5                               |
| `flutter_svg`                | `1.1.6`        | `^2.x`             | TB-Cao       | B.3.6                               |
| `permission_handler`         | `10.4.1`       | `^11.x`            | TB           | B.3.7                               |
| `flutter_chat_ui`            | `1.6.8`        | `^1.6.x/2.x`       | TB           | Kiểm tra changelog                  |
| `super_rich_text`            | `^1.0.0`       | latest             | Thấp         | Kiểm tra                            |
| `infinite_scroll_pagination` | `3.2.0`        | `^4.x`             | TB           | API `PagedChildBuilderDelegate` đổi |

### B.1.5. Lint & metrics (Phase 4)

| Package             | Hiện tại           | Mục tiêu               | Ghi chú                   |
| ------------------- | ------------------ | ---------------------- | ------------------------- |
| `flutter_lints`     | `2.0.1` / `^2.0.2` | `^5.x`                 | Đồng bộ tất cả module     |
| `dart_code_metrics` | `5.7.6`            | **GỠ BỎ** (deprecated) | Thay bằng giải pháp ở B.4 |

## B.2. Trạng thái `dependency_overrides` (gỡ bỏ)

Hiện các module có các override sau (xem pubspec). Mục tiêu cuối là **xóa hết** trừ khi resolve thực sự cần:

| Override                  | Module có                 | Hành động                                          |
| ------------------------- | ------------------------- | -------------------------------------------------- |
| `analyzer: 5.13.0`        | data, domain, app, shared | Xóa ở Phase 1                                      |
| `build_resolvers: 2.0.9`  | data, domain, app, shared | Xóa ở Phase 1                                      |
| `dart_style: 2.2.5`       | data, domain, app, shared | Xóa ở Phase 1                                      |
| `sqflite: 2.3.2`          | data, domain, app, shared | Xóa ở Phase 2 (sau khi xác nhận transitive dep OK) |
| `url_launcher_ios: 6.3.1` | app, shared               | Xóa ở Phase 2 (sau khi nâng `url_launcher`)        |

Quy trình gỡ từng override: xóa dòng → `make pub_get` → nếu version solving fail, đọc package nào yêu cầu, nâng package đó thay vì giữ override.

## B.3. Hướng dẫn migration chi tiết cho breaking changes

### B.3.0. Phase 1 — Dart 3 + Flutter SDK + Toolchain

Các bước cụ thể:

1. Cập nhật `environment.sdk` trên cả 5 file pubspec:

```yaml
# Trước (5 module)
environment:
  sdk: ">=2.17.0 <3.0.0"
  flutter: ">=1.17.0"

# Sau
environment:
  sdk: ">=3.5.0 <4.0.0"
  flutter: ">=3.24.0"
```

2. Gỡ các override `analyzer`, `build_resolvers`, `dart_style` (xem B.2).
3. Nâng `build_runner`, `freezed`, `freezed_annotation`, `injectable(_generator)`, `json_serializable`, `flutter_gen_runner`, `intl_utils` lên bản tương thích Dart 3.
4. Nâng `flutter_lints` tạm lên bản tương thích (hoặc để Phase 4).
5. `flutter upgrade` lên mốc Flutter trung gian (xem A.3).
6. Sửa lỗi Dart 3 phổ biến:
   - Sound null safety nghiêm hơn, một số cast cần `as`.
   - `class modifiers` — nếu dùng package yêu cầu `sealed`/`base`/`final`.
   - Loại bỏ API Flutter đã xóa ở các mốc (ví dụ `TextTheme.headline6` → `titleLarge`, `RaisedButton` → `ElevatedButton` nếu còn tồn tại).

Checkpoint Phase 1:

```bash
make pub_get
make force_build_all
make analyze
make test
```

### B.3.1. flutter_bloc 8 → 9

- Đa số API giữ nguyên. Chú ý:
  - `BlocProvider`, `BlocBuilder`, `BlocListener` API ổn định.
  - Một số typedef và `Bloc.observer` setup có thể đổi nhẹ.
  - Đồng bộ `bloc_test` lên `^10.x`.
- Kiểm tra `shared/lib` `BaseBloc` (theo steering) còn tương thích `on<Event>(transformer: log())`.

### B.3.2. freezed 2 → 3

Thay đổi chính: freezed 3 yêu cầu khai báo phù hợp Dart 3 sealed classes.

```dart
// Trước (freezed 2) — union types
@freezed
class AuthState with _$AuthState {
  const factory AuthState.initial() = _Initial;
  const factory AuthState.loading() = _Loading;
  const factory AuthState.success(User user) = _Success;
}

// Sau (freezed 3) — class trở thành sealed, thêm 'sealed'/'abstract'
@freezed
sealed class AuthState with _$AuthState {
  const factory AuthState.initial() = _Initial;
  const factory AuthState.loading() = _Loading;
  const factory AuthState.success(User user) = _Success;
}
```

- Với data class đơn (không union) dùng `@freezed` bình thường; freezed 3 sinh `abstract class`.
- `map`/`when` vẫn hỗ trợ nhưng khuyến khích dùng Dart 3 `switch` pattern matching.
- Regen toàn bộ `.freezed.dart` bằng `make force_build_all`.
- Sửa nơi dùng `.when`/`.map` nếu compiler báo lỗi exhaustiveness.

### B.3.3. auto_route 6 → 9 (breaking lớn)

Đây là migration nặng nhất về navigation. Các thay đổi chính qua các major version:

**(1) Khai báo Router**

```dart
// auto_route 6
@MaterialAutoRouter(
  replaceInRouteName: 'Page,Route',
  routes: <AutoRoute>[
    AutoRoute(page: HomeRoute.page, initial: true),
  ],
)
class $AppRouter {}

// auto_route 9: dùng class thật extends RootStackRouter, override defaultRouteType + routes getter
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
        AutoRoute(page: HomeRoute.page, initial: true),
      ];
}
```

**(2) Annotation page** — đã dùng `@RoutePage()` (steering xác nhận) nên phần này phù hợp v6+; giữ nguyên, chỉ regen.

**(3) Generated file** — `*.gr.dart` đổi cấu trúc; xóa và regen, không sửa tay.

**(4) Navigation API**

```dart
// v6 có thể dùng context.router.push(...) — giữ tương tự
// Kiểm tra các thay đổi: PageRouteInfo args, guards (AutoRouteGuard.onNavigation signature),
// AutoRouteObserver, và cách khai báo nested routes.
```

**(5) Guards / Middleware** — chữ ký `onNavigation(NavigationResolver resolver, StackRouter router)` có thể đổi; cập nhật theo `app/lib/navigation/middleware`.

Quy trình: nâng `auto_route` + `auto_route_generator` đồng thời → sửa `AppRouter` → `make force_build_app` → sửa call site báo lỗi → `make analyze_app` → test navigation thủ công + `make test_app`. Commit riêng.

### B.3.4. get_it 7 → 8 + injectable

- `get_it` 8: một số signature async (`getAsync`, `isReady`) tinh chỉnh; `injectable` sinh `init()` extension.
- Nâng `injectable` `^2.5.x` + `injectable_generator` `^2.6.x`.
- Regen DI: `make force_build_all` (config.dart sinh lại).
- Kiểm tra `app/lib/di` setup `GetIt.instance` còn đúng; sửa nơi đăng ký thủ công nếu API đổi.

### B.3.5. objectbox dev 2.x → 4.x (breaking rất lớn)

> Đang dùng `^2.1.1-dev.2` (bản dev) ở 3 package: `objectbox`, `objectbox_flutter_libs`, `objectbox_generator`. Nâng lên 4.x là thay đổi lớn nhất về dữ liệu.

Các bước an toàn:

1. **Backup** `data/lib/src/repository/source/database/generated/objectbox-model.json` và file `.g.dart` liên quan trước khi nâng.
2. Nâng cả 3 package objectbox lên `^4.x` cùng lúc (chúng phải đồng version).
3. Regen: `make force_build_data`. ObjectBox sinh lại binding code; **giữ nguyên `objectbox-model.json`** để bảo toàn UID/schema (tránh mất dữ liệu người dùng cũ).
4. Cập nhật native libs: trên Android `objectbox_flutter_libs` tự lo; kiểm tra `minSdkVersion`. Trên iOS chạy `pod repo update` + `pod install` trong `app/ios`.
5. Kiểm tra API query đổi: builder API (`box.query(...).build()`), `QueryBuilder`, condition operators có thể đổi tên.
6. Test đọc/ghi DB kỹ (entity create/read/update/delete) + migration schema.

```dart
// Ví dụ kiểm tra query API sau nâng cấp (xác nhận theo doc objectbox 4.x)
final query = box.query(Entity_.name.equals('abc')).build();
final results = query.find();
query.close();
```

Commit riêng, checkpoint kỹ với `make test_data`.

### B.3.6. flutter_svg 1.x → 2.x

```dart
// Trước (1.x)
SvgPicture.asset(
  'assets/images/btn_back.svg',
  color: Colors.red,
  width: 24,
);

// Sau (2.x) — 'color' bị bỏ, dùng colorFilter
SvgPicture.asset(
  'assets/images/btn_back.svg',
  colorFilter: const ColorFilter.mode(Colors.red, BlendMode.srcIn),
  width: 24,
);
```

- Tìm tất cả call `SvgPicture.asset/network/string` có `color:` và đổi sang `colorFilter:`.
- `flutter_gen` integration `flutter_svg: true` cần `flutter_gen_runner` tương thích 2.x — regen.

### B.3.7. permission_handler 10 → 11

- Cập nhật cấu hình iOS: trong `app/ios/Podfile` phần `post_install`, bật macro `PERMISSION_*` cho các permission dùng đến.
- Một số enum permission đổi/ thêm; kiểm tra nơi gọi `Permission.xxx.request()`.
- Android: kiểm tra `compileSdkVersion`/`targetSdkVersion` đủ mới.

### B.3.8. Android & iOS native (kèm theo nâng Flutter)

Android (`app/android`):

- `gradle-wrapper.properties`: nâng Gradle distribution.
- `android/build.gradle` & `settings.gradle`: nâng Android Gradle Plugin (AGP) và Kotlin theo yêu cầu Flutter mới; chuyển sang plugin DSL nếu Flutter template mới yêu cầu.
- `app/build.gradle`: kiểm tra `compileSdk`, `minSdk`, `targetSdk`, JDK 17.

iOS (`app/ios`):

- `Podfile`: nâng `platform :ios, '13.0'` (hoặc theo yêu cầu plugin mới).
- `pod repo update && pod install`.

## B.4. Thay thế dart_code_metrics (deprecated)

`dart_code_metrics` 5.7.6 đã deprecated (bản mới chuyển sang mô hình thương mại/khác). Phương án thay thế:

**Phương án A (khuyến nghị):** Dùng `dart analyze` + `flutter_lints ^5.x` + bổ sung custom lint qua `custom_lint` + `riverpod`-style lint rules nếu cần, kết hợp `dart_code_linter` (fork cộng đồng của dart_code_metrics) nếu muốn giữ các metric như cyclomatic complexity.

| Nhu cầu cũ (dart_code_metrics)      | Thay thế                                                            |
| ----------------------------------- | ------------------------------------------------------------------- |
| Lint rules nâng cao                 | `flutter_lints ^5.x` + bật thêm rules trong `analysis_options.yaml` |
| Metrics (complexity, lines-of-code) | `dart_code_linter` (community) hoặc bỏ nếu không bắt buộc           |
| `check-unused-files`                | `dart_code_linter` hoặc script tùy biến                             |
| `check-unused-l10n`                 | `dart_code_linter` hoặc bỏ                                          |

**Cập nhật cấu hình:**

1. Gỡ `dart_code_metrics` khỏi `dev_dependencies` của cả 4 module (`app`, `data`, `domain`, `shared`) và `resources`.
2. Cập nhật `melos.yaml`: bỏ/đổi các script `metrics`, `metrics_*`, `check_unused_files`, `check_unused_l10n_*`. Nếu dùng `dart_code_linter`, đổi lệnh `dart_code_metrics:metrics` → `dart_code_linter:metrics`.
3. Cập nhật `makefile`: target `metrics`, `lint`, `dart_code_metrics` điều chỉnh tương ứng (hoặc để `lint` chỉ chạy `analyze`).
4. Cập nhật `analysis_options.yaml` (root): mở rộng rule set thay cho metrics.

```yaml
# analysis_options.yaml (sau nâng cấp - ví dụ)
include: package:flutter_lints/flutter.yaml

analyzer:
  exclude:
    - "**/*.g.dart"
    - "**/*.freezed.dart"
    - "**/*.gr.dart"
    - "**/*.config.dart"
    - "**/*.mocks.dart"
    - "**/generated/**"

linter:
  rules:
    - prefer_single_quotes
    - require_trailing_commas
    # ... bổ sung theo nhu cầu
```

> Cần xác nhận trong lúc thực thi: tên/độ sẵn có của `dart_code_linter` và mức tương thích Dart 3. Nếu không bắt buộc giữ metrics, phương án tối giản là chỉ dùng `flutter_lints ^5.x` + `dart analyze`.

## B.5. Định nghĩa Checkpoint chuẩn (dùng sau mỗi phase)

```bash
# 1. Resolve dependencies trên toàn bộ module
make pub_get            # = melos bootstrap

# 2. (Khi đổi codegen/annotation) tái tạo toàn bộ code generated
make force_build_all    # build_runner build --delete-conflicting-outputs
make l10n               # regen localization (resources)

# 3. Phân tích tĩnh
make analyze            # flutter analyze tất cả module

# 4. Test
make test               # chạy test tất cả module

# 5. (Tùy chọn) build thử nhị flavor để chắc chắn native OK
make build_dev_apk
```

`make sync` gói gọn bước 1+2 (bootstrap + l10n + force_build_all) — dùng khi cần reset toàn bộ.

Tiêu chí pass một phase:

- `make pub_get` resolve thành công (không có version conflict).
- `make force_build_all` chạy hết, không lỗi codegen.
- `make analyze` không còn error (warning đã biết được ghi nhận).
- `make test` pass toàn bộ test hiện có.

## B.6. Thứ tự thực thi đề xuất (tóm tắt)

```mermaid
graph TD
    subgraph Phase1[Phase 1 - Nền tảng]
        A1[Đổi SDK constraint 5 module → Dart 3]
        A2[Gỡ override analyzer/build_resolvers/dart_style]
        A3[Nâng build_runner/freezed/injectable/json_serializable/flutter_gen/intl_utils]
        A4[flutter upgrade tới mốc trung gian]
        A5[Fix lỗi Dart 3 + freezed 3]
        A1-->A2-->A3-->A4-->A5
    end
    Phase1 --> CPa[Checkpoint]
    CPa --> Phase2[Phase 2 - Bump non-breaking + gỡ sqflite/url_launcher_ios override]
    Phase2 --> CPb[Checkpoint]
    CPb --> Phase3a[Phase 3a - flutter_bloc 9]
    Phase3a --> Phase3b[Phase 3b - auto_route 9]
    Phase3b --> Phase3c[Phase 3c - objectbox 4]
    Phase3c --> Phase3d[Phase 3d - flutter_svg 2 / permission_handler 11 / infinite_scroll_pagination]
    Phase3d --> CPc[Checkpoint sau mỗi package]
    CPc --> Phase4[Phase 4 - Bỏ dart_code_metrics + flutter_lints 5 + cập nhật melos/makefile/analysis_options]
    Phase4 --> CPd[Checkpoint]
    CPd --> Phase5[Phase 5 - flutter upgrade latest + dọn override còn lại + cập nhật steering tech.md]
```

## B.7. Cập nhật tài liệu steering sau nâng cấp

Sau khi hoàn tất, cập nhật `.kiro/steering/tech.md` để phản ánh:

- Dart SDK mới (>=3.x), Flutter version mới.
- Melos version mới.
- Thay `dart_code_metrics` bằng giải pháp lint/metrics mới.
- Cập nhật bảng "Key Libraries" với version mới.

## Error Handling

Xử lý sự cố trong quá trình migration:

| Tình huống lỗi                               | Điều kiện                                    | Phản ứng                                                                         | Khôi phục                                                      |
| -------------------------------------------- | -------------------------------------------- | -------------------------------------------------------------------------------- | -------------------------------------------------------------- |
| Version solving thất bại sau khi gỡ override | `make pub_get` báo conflict                  | Đọc package yêu cầu version cũ; nâng package đó thay vì giữ override             | Khôi phục override tạm thời nếu chưa có bản tương thích Dart 3 |
| Codegen lỗi sau bump toolchain               | `make force_build_all` fail                  | Đọc log build_runner; sửa annotation/khai báo theo guide (freezed 3, injectable) | Revert commit phase, thử nâng từng generator một               |
| Navigation hỏng sau auto_route 9             | `make analyze_app` error ở `.gr.dart`/router | Sửa `AppRouter`, guards, regen                                                   | Revert commit Phase 3b, làm lại từng route                     |
| Mất dữ liệu/schema objectbox                 | objectbox báo lỗi schema khi mở DB           | Khôi phục `objectbox-model.json` từ backup, giữ UID                              | Revert commit Phase 3c, regen với model gốc                    |
| Conflict khi merge-forward                   | git merge conflict ở pubspec/generated       | Resolve pubspec thủ công (A.5.4a), regen file generated (A.5.4b)                 | `make sync` để tái tạo toàn bộ                                 |
| Build native fail (Android/iOS)              | `make build_dev_apk`/pod install fail        | Cập nhật AGP/Gradle/JDK hoặc Podfile platform                                    | Đối chiếu template Flutter mới (`flutter create` tham chiếu)   |

## Testing Strategy

### Unit & module tests

- Chạy `make test` (toàn bộ) và per-module (`make test_app/test_domain/test_data/test_shared`) tại checkpoint mỗi phase.
- Tiêu chí: không giảm số test pass so với baseline (Phase 0).

### Build verification

- `make force_build_all` phải chạy sạch; chạy lần 2 để xác nhận codegen idempotent (không diff).
- `make analyze` 0 error trên mọi module.

### Manual smoke tests (cho breaking lớn)

- Navigation toàn bộ flow sau `auto_route` 9.
- Đọc/ghi/migrate DB sau `objectbox` 4.
- Hiển thị SVG (đổi `color` → `colorFilter`) sau `flutter_svg` 2.
- Permission flow trên iOS/Android sau `permission_handler` 11.

### Merge-forward verification

- Sau merge `main` → nhánh project: `make sync && make analyze && make test` phải pass.

## Correctness Properties

Các thuộc tính bất biến cần đúng sau toàn bộ migration:

### Property 1: Resolve được

Với mọi module ∈ {app, domain, data, shared, resources}, `flutter pub get` (qua `melos bootstrap`) thành công, không còn `dependency_overrides` thừa.

### Property 2: Codegen idempotent

Chạy `make force_build_all` hai lần liên tiếp cho kết quả giống nhau (không diff ở file generated lần 2).

### Property 3: Analyze sạch

`make analyze` trả về 0 error trên toàn bộ module.

### Property 4: Test bảo toàn

Mọi test pass trước nâng cấp vẫn pass sau nâng cấp (không giảm số test pass).

### Property 5: SDK đồng nhất

Cả 5 file `pubspec.yaml` có cùng `environment.sdk` constraint Dart 3.

### Property 6: Không file generated sửa tay

Mọi `*.g.dart`/`*.freezed.dart`/`*.gr.dart`/`*.config.dart` đều tái tạo được từ source.

### Property 7: Merge-forward an toàn

Sau khi merge `main` vào một nhánh project và chạy `make sync`, project build + test pass (conflict generated được giải bằng regen, không thủ công).

### Property 8: Build native OK

`make build_dev_apk` (và iOS nếu có môi trường) thành công.

## B.9. Dependencies (công cụ cần có khi thực thi)

- Flutter SDK (qua FVM khuyến nghị), Dart SDK đi kèm.
- Melos (bản nâng cấp) cài global: `dart pub global activate melos`.
- CocoaPods (macOS, cho iOS).
- Android SDK + JDK 17, Gradle (qua wrapper).
- `lcov`/`genhtml` (cho `make test_coverage`, tùy chọn).
- Quyền truy cập pub.dev để resolve version mới nhất.

