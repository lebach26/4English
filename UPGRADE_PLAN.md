# Kế hoạch nâng cấp dự án — aiWallet (Flutter monorepo)

> Tài liệu này mô tả kế hoạch nâng cấp toàn diện từ toolchain đến dependencies,
> thực hiện **từng bước một**, mỗi bước có mục tiêu rõ ràng, cách làm, và cách
> kiểm chứng trước khi sang bước tiếp theo.
>
> **Nguyên tắc vàng:** Sau MỖI bước, chạy `flutter analyze` + build lại app.
> Nếu hỏng thì dừng, sửa hoặc revert bước đó trước khi đi tiếp. KHÔNG gộp nhiều
> bước lớn vào một lần.

---

## Trạng thái: ĐÃ HOÀN THÀNH (giai đoạn 1)

Build Android thành công: `✓ Built build/app/outputs/flutter-apk/app-develop-debug.apk`
`flutter analyze`: **0 error** (112 lint info/warning còn lại, không chặn build).
`build_runner`: chạy sạch, 177 outputs.

### Kết quả nâng cấp

| Thành phần | Trước | Sau |
|---|---|---|
| Flutter | 3.16.1 | **3.27.4** |
| Dart | 3.2.1 | **3.6.2** |
| Dart SDK constraint | `>=2.17.0 <3.0.0` | **`>=3.0.0 <4.0.0`** (cả 5 module) |
| Android Gradle Plugin | 7.0.3 | **7.4.2** |
| Gradle wrapper | 7.3.3 | **7.6.4** |
| Java | 17.0.12 | giữ nguyên |
| `compileSdkVersion` | 34 | giữ 34 (AGP 7.4.2 xử lý tốt) |
| `minSdkVersion` / `targetSdkVersion` | 26 / 33 | giữ nguyên |

---

## 0. Hiện trạng ban đầu (baseline)

| Thành phần | Version ban đầu | Ghi chú |
|---|---|---|
| Flutter | 3.16.1 (11/2023) | Kênh stable, đã ~2 năm |
| Dart | 3.2.1 | Bị chặn bởi SDK constraint `<3.0.0` |
| Android Gradle Plugin (AGP) | 7.0.3 | Quá cũ, không link được `compileSdk` 34/35 |
| Gradle wrapper | 7.3.3 | Cần nâng cùng AGP |
| Java | 17.0.12 | OK, đủ mới cho AGP 8.x |
| `compileSdkVersion` | 35 (sửa sai) | AGP 7.0.3 không hỗ trợ → gây lỗi AAPT2 |
| `minSdkVersion` | 26 | Giữ nguyên |
| `targetSdkVersion` | 34 | Giữ nguyên/điều chỉnh sau |

### Cấu trúc monorepo (thứ tự phụ thuộc)

```
resources  (không phụ thuộc module nào)
   ↑
shared     (dùng resources)
   ↑
domain     (dùng shared, resources)
   ↑
data       (dùng domain, shared)
   ↑
app        (dùng domain, data, shared, resources)  ← module chạy được
```

> **Quan trọng:** Luôn nâng cấp theo thứ tự từ dưới lên: `resources → shared →
> domain → data → app`. Module ở dưới ổn định thì module trên mới build được.

### Vấn đề đã biết (nợ kỹ thuật)

- Dart SDK constraint `>=2.17.0 <3.0.0` ở cả 5 module → chặn toàn bộ Dart 3.
- Nhiều `dependency_overrides` thủ công (`analyzer`, `build_resolvers`,
  `dart_style`, `sqflite`) — dấu hiệu đang "vá" xung đột version.
- Package đã ngừng phát triển: `js`, `build_resolvers`, `build_runner_core`.
- 23 package trực tiếp đang bị khóa ở version cũ.
- Một số breaking lớn tiềm ẩn: `auto_route` 6→11, `freezed` 2→3, `flutter_svg`
  1→2, `permission_handler` 10→13, `flutter_bloc` 8→9.

---

## 1. Chuẩn bị an toàn (bắt buộc, làm trước tiên)

**Mục tiêu:** Có điểm khôi phục để không mất việc nếu nâng cấp hỏng.

**Cách làm:**
1. Commit toàn bộ thay đổi hiện tại lên một nhánh riêng:
   ```
   git checkout -b chore/upgrade-toolchain
   git add -A && git commit -m "chore: snapshot trước khi nâng cấp"
   ```
2. Ghi lại version lock hiện tại (để so sánh/khôi phục):
   ```
   cp app/pubspec.lock app/pubspec.lock.backup
   ```
3. Đảm bảo build hiện tại chạy được TRƯỚC khi nâng (xem Bước 1.1).

### 1.1 Khôi phục build về trạng thái chạy được

**Tại sao:** Lỗi AAPT2 hiện tại là do `compileSdkVersion 35` không tương thích
AGP 7.0.3. Cần đưa về mức chạy được để có baseline "xanh" trước khi nâng cấp.

**Cách làm:** Trong `app/android/app/build.gradle`, tạm hạ:
```groovy
android {
    compileSdkVersion 33   // mức AGP 7.0.3 build ổn
    ...
    defaultConfig {
        targetSdkVersion 33
    }
}
```

**Kiểm chứng:**
```
make run_dev
```
App phải build và chạy được. Đây là mốc "trạng thái xanh" để bắt đầu.

> Sau khi hoàn tất toàn bộ nâng cấp AGP (Bước 3), ta sẽ nâng lại `compileSdk`
> lên 34/35 đúng cách.

---

## 2. Nâng Flutter & Dart SDK

**Mục tiêu:** Đưa Flutter/Dart lên bản mới để mở khoá version dependency mới hơn.

> **Lưu ý:** Đây là bước nhảy lớn (Flutter 3.16 → 3.35 là ~2 năm). Cân nhắc nâng
> theo **nấc trung gian** thay vì nhảy thẳng, để dễ khoanh vùng lỗi:
> `3.16 → 3.19 → 3.24 → 3.29 → 3.35`. Nếu muốn nhanh, có thể nhảy thẳng lên
> `3.24` (bản có Dart 3.5, tương thích tốt với nhiều package) rồi đánh giá tiếp.

**Cách làm:**
1. Nâng Flutter bằng công cụ bạn đang dùng (fvm khuyến nghị để cô lập version):
   ```
   fvm install 3.24.5
   fvm use 3.24.5
   ```
   (hoặc `flutter upgrade` nếu dùng global — kém an toàn hơn khi có nhiều dự án)
2. Cập nhật Dart SDK constraint ở **cả 5 module** (`resources`, `shared`,
   `domain`, `data`, `app`) trong `environment`:
   ```yaml
   environment:
     sdk: ">=3.0.0 <4.0.0"   # bỏ trần <3.0.0
   ```

**Tại sao đổi constraint:** Trần `<3.0.0` khiến pub resolver từ chối mọi package
đã yêu cầu Dart 3. Đây là nút thắt chính khiến 23 package không nâng được.

**Kiểm chứng:**
```
flutter --version          # xác nhận version mới
flutter pub get            # từng module, từ dưới lên
flutter analyze            # xem lỗi ngôn ngữ (thường ít, Dart 3 tương thích ngược tốt)
```
Sửa các lỗi analyze phát sinh (thường liên quan tới thay đổi API nhỏ của SDK).

---

## 3. Nâng Android toolchain (AGP + Gradle)

**Mục tiêu:** Cho phép `compileSdkVersion` 34/35 và tương thích plugin hiện đại.

**Ma trận tương thích cần tuân thủ:**
- AGP 8.x cần Gradle 8.x và Java 17 (bạn đã có Java 17 ✓).
- Flutter 3.24+ hoạt động tốt với AGP 8.1–8.3.

**Cách làm (thực hiện tuần tự, không gộp):**

### 3.1 Nâng Gradle wrapper
`app/android/gradle/wrapper/gradle-wrapper.properties`:
```properties
distributionUrl=https\://services.gradle.org/distributions/gradle-8.4-bin.zip
```

### 3.2 Nâng AGP
`app/android/build.gradle`:
```groovy
dependencies {
    classpath 'com.android.tools.build:gradle:8.1.4'
    classpath "org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version"
}
```

### 3.3 Bổ sung `namespace` (AGP 8 bắt buộc)
AGP 8 yêu cầu mỗi module Android khai báo `namespace`. Module `app` đã có
(`namespace "vn.com.aiWallet.app"`). Kiểm tra các plugin/module con nếu build
báo thiếu namespace.

### 3.4 Nâng compileSdk/targetSdk lên đúng mức
`app/android/app/build.gradle`:
```groovy
android {
    compileSdkVersion 34    // hoặc 35 nếu plugin yêu cầu
    defaultConfig {
        targetSdkVersion 34
    }
}
```

**Kiểm chứng:**
```
flutter clean
make run_dev
```
Build Android phải thành công, không còn lỗi AAPT2/link.

> **Nếu gặp lỗi:** Chạy `flutter run --stacktrace` để lấy stack trace, đọc module
> nào báo thiếu `namespace` hoặc xung đột resource, sửa từng cái.

---

## 4. Gỡ bỏ dependency_overrides thủ công

**Mục tiêu:** Loại bỏ các bản "vá" version không còn cần thiết sau khi SDK mới.

**Tại sao:** Các override `analyzer`, `build_resolvers`, `dart_style` được thêm
để ép version cũ tương thích nhau. Sau khi nâng Dart/Flutter, chúng thường thừa
và có thể gây kẹt version cho các generator (`freezed`, `injectable`,
`build_runner`).

**Cách làm:**
1. Xoá lần lượt từng dòng trong `dependency_overrides` (ở cả 5 module).
2. Sau mỗi lần xoá, chạy `flutter pub get` để xem resolver có tự giải quyết
   được không. Nếu xung đột quay lại, giữ lại override đó và ghi chú lý do.

**Kiểm chứng:**
```
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```
Code generation phải chạy sạch.

---

## 5. Nâng dependencies theo nhóm

**Mục tiêu:** Cập nhật package, xử lý breaking change có kiểm soát.

> **Nguyên tắc:** Nâng theo NHÓM nhỏ (2–4 package liên quan), không nâng tất cả
> một lúc. Mỗi nhóm xong thì analyze + chạy thử phần liên quan.

### 5.1 Nhóm an toàn (patch/minor, ít rủi ro) — làm trước
Các package chỉ lệch minor, thường không breaking:
`flutter_spinkit`, `flutter_carousel_widget`, `flutter_advanced_segment`,
`cupertino_icons`, `get_it`.

Cách làm: nới version trong pubspec rồi `flutter pub get`.

### 5.2 Nhóm code generation (làm cùng nhau vì liên quan chặt)
`freezed` + `freezed_annotation` + `json_serializable` + `build_runner` +
`injectable` + `injectable_generator` + `auto_route` + `auto_route_generator`.

**Breaking cần lưu ý:**
- `freezed` 2→3: thay đổi cú pháp một số annotation.
- `auto_route` 6→11: **breaking lớn** — thay đổi cách khai báo route, cú pháp
  `@RoutePage`, generator khác. Cần đọc migration guide và sửa router.

Sau khi nâng: **bắt buộc** chạy lại generator:
```
flutter pub run build_runner build --delete-conflicting-outputs
```

### 5.3 Nhóm platform/native (rủi ro cao, test trên máy thật)
`permission_handler` 10→13, `share_plus`, `package_info_plus`, `image_picker`,
`webview_flutter`, `path_provider`.

**Breaking cần lưu ý:**
- `permission_handler` 10→13: API xin quyền thay đổi, cấu hình Android/iOS khác.
- Các plugin `*_plus`: thường thay đổi cấu hình manifest/Info.plist.

### 5.4 Nhóm UI/state
`flutter_bloc` 8→9 (kiểm tra API `BlocProvider`, `MultiBlocListener`),
`flutter_svg` 1→2 (đổi cách load asset SVG), `flutter_chat_ui`.

### 5.5 Xử lý package đã discontinued
`js`, `build_resolvers`, `build_runner_core` — kiểm tra chúng đến từ đâu
(thường là transitive). Sau khi nâng generator ở 5.2, chúng thường tự biến mất.

**Kiểm chứng sau mỗi nhóm:**
```
flutter analyze
flutter pub run build_runner build --delete-conflicting-outputs   # nếu nhóm liên quan gen
make run_dev
```

---

## 6. Nâng dev tooling & lint

**Mục tiêu:** Đồng bộ công cụ dev với SDK mới.

**Cách làm:**
- `flutter_lints` 2→ mới nhất tương thích (kiểm tra `analysis_options.yaml`).
- `dart_code_metrics` 5.7.6 — kiểm tra bản mới, cấu hình có thể đổi.
- `mocktail`, `bloc_test` — nâng để tương thích Dart 3.

**Kiểm chứng:**
```
flutter analyze     # xử lý lint mới phát sinh
flutter test        # chạy test suite (nếu có)
```

---

## 7. Kiểm thử tổng thể (regression)

**Mục tiêu:** Đảm bảo app hoạt động đúng sau toàn bộ nâng cấp.

**Checklist chạy tay trên cả Android + iOS:**
- [ ] App khởi động không crash (đặc biệt luồng onboarding — nơi từng có lỗi
      `LateInitializationError` của `AppDimen`).
- [ ] Màn hình Tạo ví: bàn phím hiện không overflow, currency picker scroll được.
- [ ] Màn hình Tùy chỉnh: language picker scroll được.
- [ ] Danh sách ví (wallet cards) không overflow.
- [ ] Thêm/sửa/xoá giao dịch, danh mục hoạt động (Drift DB + `Category` class).
- [ ] Notification service xin quyền và schedule được (API mới 15.x).
- [ ] Đổi theme sáng/tối, đổi ngôn ngữ.
- [ ] Build release: `flutter build apk --flavor develop` và
      `flutter build ios` không lỗi.

---

## 8. Dọn dẹp & chốt

**Cách làm:**
- Xoá file tạm: `app/pubspec.lock.backup`.
- Cập nhật `README.md` với version Flutter/Dart/AGP mới.
- Commit theo từng bước có ý nghĩa (không dồn 1 commit khổng lồ).
- Ghi chú lại các breaking change đã xử lý để team biết.

---

## Bảng theo dõi tiến độ

| Bước | Nội dung | Trạng thái |
|---|---|---|
| 1 | Chuẩn bị an toàn + khôi phục build xanh | ☑ |
| 2 | Nâng Flutter & Dart SDK (3.16.1 → 3.27.4) | ☑ |
| 3 | Nâng AGP (7.0.3 → 7.4.2) + Gradle (7.3.3 → 7.6.4) | ☑ |
| 4 | Gỡ dependency_overrides thừa (5 module) | ☑ |
| 5.2 | Nâng nhóm code generation | ☑ |
| 5.4 | Nâng nhóm UI/state (một phần) | ☑ |
| 5.5 | Xử lý package discontinued (`dart_code_metrics` đã gỡ) | ☑ |
| 6 | Nâng dev tooling & lint | ☑ |
| 7 | Kiểm thử regression trên thiết bị | ☐ **cần bạn chạy tay** |
| 5.3 | Nâng nhóm platform/native (permission_handler, share_plus…) | ☐ để sau |
| 5.1 | Nâng nốt các package minor còn lại | ☐ để sau |

---

## Chi tiết các thay đổi đã thực hiện

### Toolchain
- Flutter: `git checkout 3.27.4` tại `/Users/bachle/Desktop/Utils/tools/flutter`
  (cài dạng global git checkout, không dùng fvm).
- AGP `7.0.3` → `7.4.2` trong `app/android/build.gradle`.
- Gradle wrapper `7.3.3` → `7.6.4`.

### SDK constraint (cả 5 module)
`>=2.17.0 <3.0.0` → `>=3.0.0 <4.0.0`

### Gỡ dependency_overrides lỗi thời
Đã gỡ khỏi cả `pubspec.yaml` và `pubspec_overrides.yaml` của 4 module:
`analyzer 5.13.0`, `build_resolvers 2.0.9`, `dart_style 2.2.5`, `sqflite 2.3.2`,
`url_launcher_ios 6.3.1`.

### Dependencies đã nâng (app)
| Package | Trước | Sau |
|---|---|---|
| `auto_route` | 6.0.3 | ^7.9.2 |
| `auto_route_generator` | 6.0.1 | ^7.3.2 |
| `flutter_svg` | 1.1.6 | ^2.0.9 |
| `infinite_scroll_pagination` | 3.2.0 | ^4.0.0 |
| `injectable` | 2.1.2 | ^2.3.2 |
| `injectable_generator` | 2.1.6 | ^2.4.1 |
| `freezed` | 2.1.1 | ^2.4.7 |
| `build_runner` | 2.4.6 | ^2.4.13 |
| `flutter_gen_runner` | 4.1.6 | 5.4.0 (ghim) |
| `flutter_lints` | 2.0.1 | ^3.0.1 |
| `mocktail` | 0.3.0 | ^1.0.3 |
| `intl` | ^0.18.0 | ^0.19.0 (3 module) |
| `flutter_chat_ui` | 1.6.8 | ^1.6.12 |
| `dart_code_metrics` | 5.7.6 | **đã gỡ** (discontinued) |

Các module `domain`, `data`, `shared` được nâng đồng bộ nhóm generator
(`build_runner`, `freezed`, `injectable_generator`, `flutter_lints`, `mocktail`).

### Override bắt buộc phải giữ (có lý do)
Trong `app/pubspec_overrides.yaml`:
```yaml
win32: 5.5.4                  # 5.13+ lỗi FFI 'Array' annotation trên Dart 3.6;
                              # 5.14+ lại yêu cầu Dart 3.7. 5.5.4 là bản khớp.
flutter_gen_core: 5.4.0       # 5.9+ dùng DartFormatter.latestLanguageVersion
                              # (chỉ có ở dart_style 3.x, cần Dart 3.7+)
frontend_server_client: 4.0.0 # bản 3.2.0 tìm frontend_server.dart.snapshot (JIT)
                              # không còn tồn tại; 4.0.0 hỗ trợ AOT snapshot
```
> Ba override này là **nút thắt để lên Dart 3.7+**. Khi nâng Flutter tiếp lên
> 3.29+ (Dart 3.7), hãy thử gỡ cả ba.

### Sửa code do breaking change
- `hashValues(...)` → `Object.hash(...)` tại `smooth_radius.dart` và
  `smooth_rectangle_border.dart` (API bị xóa ở Flutter 3.x).
- `my_app.dart`: auto_route 7 bỏ `initialRoutes` ở `delegate()` → chuyển sang
  `deepLinkBuilder` trả về `DeepLink(initialRoutes)`.
- `my_app.dart`: bỏ `useInheritedMediaQuery` (deprecated, bị ignore) và đổi
  `textScaleFactor: 1.0` → `textScaler: TextScaler.noScaling`.

### Dọn dẹp
- Xoá `app/lib/data/local/app_database.g.dart` — file Drift generated **mồ côi**
  (source `app_database.dart` không còn tồn tại). Đây là nguồn của ~600 lỗi
  compile. Lưu ý: tầng code Drift (ví/danh mục/giao dịch) và `notification_service`
  hiện **không có trong workspace**; nếu định đưa lại, cần thêm `drift`,
  `drift_dev`, `sqlite3_flutter_libs` vào `pubspec.yaml` (trước đây bị thiếu).

---

## Việc còn lại

### Bắt buộc: kiểm thử tay trên thiết bị
Build đã xanh nhưng **chưa chạy thử runtime**. Cần kiểm tra theo checklist ở Bước 7,
đặc biệt luồng điều hướng vì `auto_route` vừa nhảy 6→7 (`deepLinkBuilder` thay
`initialRoutes` — cần xác nhận route khởi động đúng).

```
make run_dev
```

### Nên làm tiếp (không gấp)
- Nâng nhóm platform/native: `permission_handler` 10→13, `share_plus`,
  `package_info_plus`, `image_picker`, `webview_flutter`.
- Dọn 112 lint warning (unused import, prefer_const…) — chạy
  `dart fix --apply` xử lý được phần lớn.
- Nâng Flutter lên 3.29+ (Dart 3.7) để gỡ được 3 override bắt buộc ở trên.

---

## Ghi chú kinh nghiệm (để lần sau đỡ mất thời gian)

Chuỗi lỗi gặp phải và nguyên nhân thật, xếp theo thứ tự đã gỡ:

1. **`AAPT2 ... Unexpected error during link`** — không phải thiếu SDK, mà do
   AAPT2 đi kèm AGP 7.0.3 quá cũ so với platform SDK 34/35. Nâng AGP là cách
   duy nhất; hạ `compileSdk` chỉ là giải pháp tạm.
2. **`Failed to precompile build script`** — thông điệp này gây nhiễu, không nêu
   nguyên nhân. Cách chẩn đoán hiệu quả: `dart compile kernel
   .dart_tool/build/entrypoint/build.dart` để lộ lỗi thật, và chạy `--verbose`
   rồi `grep` quanh `Usage: dart` để thấy lệnh sai.
3. Nguyên nhân cuối cùng của (2) là `frontend_server_client 3.2.0` tìm file
   snapshot JIT đã bị SDK mới xoá. Nâng lên 4.0.0 mới xử lý được — **nâng Flutter
   không giải quyết được vấn đề này**.
4. **Gỡ `dependency_overrides` cũ sẽ làm lộ xung đột generator** đang bị che.
   Phải nâng cả nhóm code-gen ở **tất cả module** cùng lúc, không nâng lẻ.

## Rủi ro & khuyến nghị

- `auto_route` 6→7 đã xong nhưng **routing là phần dễ lỗi runtime nhất** — ưu tiên
  test luồng điều hướng trước.
- Ba `dependency_overrides` còn lại là ràng buộc cứng do Dart 3.6. Đừng gỡ lẻ
  từng cái; gỡ cùng lúc khi lên Dart 3.7+.
- Flutter đang là **global git checkout** — việc nâng lên 3.27.4 ảnh hưởng mọi dự
  án Flutter khác trên máy. Nếu cần quay lại:
  `git -C /Users/bachle/Desktop/Utils/tools/flutter checkout 3.16.1`
- Cân nhắc dùng fvm về sau để cô lập version theo từng dự án.
