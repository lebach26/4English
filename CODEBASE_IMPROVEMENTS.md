# Đề xuất cải thiện codebase — aiWallet

> **Trạng thái:** Tài liệu ĐỀ XUẤT. Chưa áp dụng bất kỳ thay đổi nào.
> **Bối cảnh:** Viết sau khi hoàn tất nâng cấp toolchain (xem `UPGRADE_PLAN.md`).
> Build Android đã xanh, nhưng quá trình kiểm tra phát hiện nhiều vấn đề tiềm ẩn
> chưa được xử lý.
>
> **Cách đọc:** Mỗi mục ghi rõ **đã kiểm chứng bằng cách nào**. Những mục ghi
> "chưa kiểm chứng" là suy luận từ đọc code, cần xác nhận thêm trước khi sửa.

---

## Trạng thái: ĐÃ XỬ LÝ XONG (trừ iOS bị chặn bởi môi trường)

| Hạng mục | Trạng thái |
|---|---|
| `flutter pub get` — cả 5 module | ✅ OK (trước: `resources` fail) |
| `flutter analyze` — cả 5 module | ✅ **0 error** |
| `flutter test` — cả 5 module | ✅ All tests passed (trước: 3 module fail) |
| `build_runner` | ✅ 702 outputs, sạch |
| `flutter build apk --debug` | ✅ Built |
| `make build_dev_apk` | ✅ Chạy tới Gradle (cần keystore để ký — xem ghi chú) |
| Lint warning | Giảm từ ~230 → 118 |
| iOS build | ⚠️ **Bị chặn bởi Xcode 16.2 vs macOS 26.2** — xem mục 8 |

### Đã sửa những gì

1. Thêm override `win32: 5.5.4` cho `domain`, `data`, `shared` → test chạy được.
2. Gỡ `dart_code_metrics` khỏi `resources`, bật `flutter_lints` → `pub get` OK.
3. Tách `build_and_run_app.sh` thành 2 nhánh run/build → `make build_*` chạy được.
4. Dọn 8 script melos hỏng, sửa `flutter format` → `dart format`, đổi toàn bộ
   `flutter pub run` → `dart run`, gỡ package glob `initializer/**` không tồn tại.
5. Xoá `tools/dart_code_metrics.sh` và các target chết trong `makefile`.
6. `data/analysis_options.yaml`: thay `strong-mode` (đã bị xoá ở Dart 3) bằng `language:`.
7. `device_utils.dart`: bỏ API deprecated `MediaQueryData.fromWindow` /
   `WidgetsBinding.instance.window` → dùng `platformDispatcher.implicitView`.
8. `AppColors.current`, `AppDimen.current`: bỏ `static late` → gán giá trị mặc định
   (diệt hẳn class lỗi `LateInitializationError`).
9. `dart fix --apply` toàn bộ 5 module: 101 fix trong 53 file.
10. iOS: khai báo `platform :ios, '13.0'`, đồng bộ `MinimumOSVersion` 11.0 → 13.0,
    tái tạo Pods, và **sửa lỗi cấu hình `EXCLUDED_ARCHS`** (xem mục 8).

### Phát hiện ngoài dự kiến

**`mocktail` 1.x KHÔNG làm vỡ test.** Tôi đã cảnh báo rủi ro cao ở bản trước; sau
khi sửa `win32` và chạy thật thì test `data` pass ngay, không cần migrate gì.

**`make build_dev_apk` cần keystore.** Nó build ở chế độ release (mặc định của
`flutter build apk`) và dừng ở `SigningConfig "release" is missing required
property "storeFile"`. Đã kiểm chứng: `android/local.properties` không có cấu hình
keystore và file này bị `.gitignore` — **đúng về bảo mật**. Đây là điều kiện môi
trường có sẵn, không phải lỗi nâng cấp. Dev/CI phải tự cung cấp keystore.

---

## P0 — Đang hỏng, cần sửa trước

### 1. `make build_*` hỏng — flag `--hot` truyền sai vào lệnh build

**Đã kiểm chứng:**
- `flutter build apk --flavor develop --hot` → `Could not find an option named "hot"`. **Hỏng thật.**
- `flutter run --observatory-port=8181 -d <device>` → flag **được chấp nhận**, chạy tới bước tìm device bình thường.

`tools/build_and_run_app.sh:22` dùng **một dòng lệnh chung** cho cả `run` và `build`:
```bash
cmd="flutter $2 $3 $4 -t lib/main.dart --flavor $1 $dart_define \
     --no-enable-impeller --observatory-port=$VM_SERVICE_PORT --hot"
```

| Flag | Trạng thái thực tế |
|---|---|
| `--hot` | **Chỉ hợp lệ với `flutter run`.** Với `flutter build apk/appbundle/ios/ipa` thì bị từ chối → **toàn bộ `make build_*` (`makefile:133-161`) hỏng** |
| `--observatory-port` | **Vẫn dùng được** ở Flutter 3.27 (bị ẩn khỏi `--help` nhưng còn được chấp nhận). Không phải blocker. Nên đổi sang `--dds-port` để chuẩn bị cho tương lai, nhưng không gấp |
| `--no-enable-impeller` | Còn hợp lệ, nhưng **không có tác dụng trên iOS** — xem mục 8 |

> **Đính chính:** Bản đầu của tài liệu này nói `--observatory-port` đã bị xoá và
> làm hỏng `make run_dev`. **Sai.** Tôi suy luận từ việc flag không xuất hiện
> trong `--help`, nhưng thực tế nó chỉ bị ẩn. `make run_dev` **hoạt động bình thường**.

**Đề xuất:** Tách script thành 2 nhánh `run` / `build`, chỉ truyền `--hot` cho
nhánh `run`.

**Rủi ro nếu bỏ qua:** Không build được APK/bundle/IPA qua `make` (phải gõ lệnh
`flutter build` tay). `make run_dev` không bị ảnh hưởng.

---

### 2. Module `resources` không resolve được dependency

**Đã kiểm chứng:** chạy `flutter pub get` trong `resources/` → `Failed to update packages`.

Nguyên nhân: `resources/pubspec.yaml:18` vẫn giữ `dart_code_metrics: 5.7.6`
(package đã ngừng phát triển). Nó ghim `analyzer >=5.1.0 <5.14.0`, trong khi
`intl_utils ^2.8.7` cần `analyzer ^6.0.0`. Hai ràng buộc loại trừ nhau.

> Trong quá trình nâng cấp, `dart_code_metrics` đã được gỡ khỏi `app`, `domain`,
> `data`, `shared` — nhưng **sót ở `resources`**.

**Đề xuất:** Gỡ `dart_code_metrics` khỏi `resources/pubspec.yaml`. Nếu team vẫn
muốn công cụ đo metrics, cân nhắc `dart_code_linter` (bản fork còn được maintain)
và áp dụng đồng loạt cho cả 5 module thay vì chỉ một.

**Rủi ro nếu bỏ qua:** `melos bootstrap` hỏng → CI hỏng; module `resources`
(chứa l10n) không build lại được khi cần.

---

### 3. `flutter test` hỏng ở `domain`, `data`, `shared`

**Đã kiểm chứng:** chạy `flutter test` trong `data/` → lỗi compile
`UnmodifiableUint8ListView not found` từ `win32-5.0.9`.

Version `win32` thực tế mỗi module:

| Module | win32 | Trạng thái |
|---|---|---|
| `app` | 5.5.4 | OK (đã có override) |
| `domain` | 5.0.9 | **hỏng** |
| `data` | 5.0.9 | **hỏng** |
| `shared` | 5.0.9 | **hỏng** |

`win32 5.0.9` dùng `UnmodifiableUint8ListView` — API đã bị xoá ở Dart 3.4+.
Lúc nâng cấp tôi chỉ thêm override vào `app/pubspec_overrides.yaml`.

**Đề xuất:** Thêm `win32: 5.5.4` vào `pubspec_overrides.yaml` của `domain`,
`data`, `shared`. Tốt hơn nữa: chuyển các override dùng chung vào **một chỗ duy
nhất** do melos quản lý (xem mục 9) để tránh lặp lại kiểu sai sót này.

**Rủi ro nếu bỏ qua:** Không chạy được test ở 3 module; CI test job luôn đỏ.

---

## P1 — Tooling hỏng, ảnh hưởng quy trình

### 4. 8 script melos gọi package không còn tồn tại

**Đã kiểm chứng:** đọc `melos.yaml`.

Các script gọi `dart_code_metrics` (đã gỡ khỏi 4/5 module):
`melos.yaml` dòng 133 (`metrics`), 137, 141, 145, 149, 185 (`check_unused_files`),
205, 209 (`check_unused_l10n_*`).

Kéo theo hỏng dây:
- `melos.yaml:172` — `lint:` = `analyze && metrics` → hỏng
- `melos.yaml:176` — `format_lint:` = `format && lint` → hỏng
- `makefile:55-68`, `makefile:164-165` + `tools/dart_code_metrics.sh` → hỏng

**Đề xuất:** Gỡ hoặc thay thế nhóm script metrics. Nếu gỡ, nhớ dọn cả
`makefile` và `tools/dart_code_metrics.sh` để không để lại target chết.

---

### 5. Script `format` dùng lệnh đã bị xoá

**Đã kiểm chứng:** đọc `melos.yaml:129` — script gọi `flutter format`.

`flutter format` **đã bị xoá** từ Flutter 3.x, thay bằng `dart format`.

Ngoài ra dòng này còn lỗi quoting shell: dùng `"` lồng trong `"` chưa escape
(`"find . -name "*.dart" ...`), nên kể cả sửa tên lệnh thì vẫn có thể chạy sai.

**Đề xuất:** Viết lại script dùng `dart format`, và chuyển phần tìm file sang
dùng single-quote để tránh lồng quote.

---

### 6. `flutter pub run` đã deprecated ở nhiều chỗ

**Đã kiểm chứng:** đọc `melos.yaml` (dòng 18-101) và `makefile` (dòng 2, 5, 8).

`flutter pub run` / `pub run` in cảnh báo deprecated trên 3.27, nên thay bằng
`dart run`.

**Đề xuất:** Thay toàn bộ `flutter pub run X:Y` → `dart run X:Y`. Ít rủi ro,
làm gọn một lượt.

---

### 7. Cấu hình lint chưa phủ hết, có tuỳ chọn đã bị xoá

**Đã kiểm chứng một phần.**

- Chỉ có 2 file `analysis_options.yaml`: ở **root** và ở `data/`.
  `app`, `domain`, `shared`, `resources` không có file riêng.
- Root **không có `pubspec.yaml`** (đã kiểm chứng: `ls pubspec.yaml` → không tồn
  tại). Root options file lại `include: package:flutter_lints/flutter.yaml` —
  include này chỉ resolve được khi analyze từ trong module có `flutter_lints`.
  Khi mở cả repo trong IDE, phần code ngoài module sẽ không được lint.
- `resources/pubspec.yaml:19` có `flutter_lints` **bị comment out** → module này
  thực tế không được lint.
- `data/analysis_options.yaml:12-13` dùng `strong-mode: implicit-dynamic: true`
  — tuỳ chọn này **đã bị xoá khỏi analyzer** ở Dart 3.
  *Lưu ý: khi chạy `flutter analyze` trong `data/` tôi **không** thấy cảnh báo về
  nó, nên tác động thực tế có vẻ chỉ là cấu hình bị bỏ qua im lặng, không phải lỗi.*

**Đề xuất:** Thống nhất một `analysis_options.yaml` gốc dùng đường dẫn tương đối
(không qua `package:`), mỗi module include lại; bật `flutter_lints` cho
`resources`; thay `strong-mode` bằng `strict-casts` / `strict-raw-types`.

---

### 8. iOS — đã sửa cấu hình, còn bị chặn bởi Xcode quá cũ

**Đã sửa (kiểm chứng bằng `flutter build ios`):**

| Nơi | Trước | Sau |
|---|---|---|
| `app/ios/Podfile:2` | `# platform :ios, '11.0'` (comment) | `platform :ios, '13.0'` |
| `AppFrameworkInfo.plist` | `MinimumOSVersion = 11.0` | `13.0` (khớp Xcode project) |
| `ios/Pods`, `.symlinks`, `Podfile.lock` | pin theo bộ plugin cũ | đã xoá + `pod install` lại |
| `Runner.xcodeproj` | `EXCLUDED_ARCHS = $(ARCHS_STANDARD_64_BIT)` | **đã gỡ** |

#### Lỗi cấu hình đáng chú ý: `EXCLUDED_ARCHS` tự vô hiệu hoá chính nó

Build iOS thất bại với:
```
Binary .../Flutter.framework/Flutter does not contain architectures ""
```

Nguyên nhân: project khai báo
```
ARCHS          = "$(ARCHS_STANDARD_64_BIT)"
EXCLUDED_ARCHS = "$(ARCHS_STANDARD_64_BIT)"   ← loại trừ đúng cái vừa include
```
→ `ARCHS − EXCLUDED_ARCHS = ∅`, nên chuỗi architecture rỗng.

Đây là **lỗi có sẵn trong repo**, không do nâng cấp. Đã gỡ 4 dòng
`EXCLUDED_ARCHS` vô điều kiện, và sửa `EXCLUDED_ARCHS[sdk=iphonesimulator*]` từ
`"i386 arm64"` → `i386` (giữ `arm64` vì máy Apple Silicon cần nó cho simulator).

Backup project gốc ở `/tmp/project.pbxproj.bak`.

**Kết quả:** lỗi architecture đã hết, `pod install` chạy tốt, Xcode build đi tới
bước compile asset catalog.

#### Còn lại: Xcode quá cũ so với macOS (không sửa được bằng code)

```
Error (Xcode): Failed to launch AssetCatalogSimulatorAgent via CoreSimulator spawn
```

**Đã kiểm chứng:** `xcodebuild -version` → **Xcode 16.2** (cuối 2024);
`sw_vers` → **macOS 26.2**. Đã thử build lại 2 lần, lỗi lặp nhất quán.

CoreSimulator của Xcode 16.2 không tương thích host macOS 26.2. Đây là **vấn đề
môi trường**, cần **cập nhật Xcode** — tôi không tự làm vì đây là tải về rất lớn
và là quyết định của bạn.

**Việc bạn cần làm:** cập nhật Xcode lên bản hỗ trợ macOS 26, rồi chạy lại:
```
flutter build ios --flavor develop --debug --no-codesign
```

#### Chính sách Impeller — cần bạn quyết

`--no-enable-impeller` chỉ có tác dụng với `flutter run` **trên Android**. Nghĩa là:
- `make run_dev` (Android): Impeller **tắt**
- Mọi bản build (`flutter build apk/ios`): Impeller **bật** (mặc định)
- iOS: Impeller **luôn bật**, muốn tắt phải thêm `FLTEnableImpeller=false` vào
  `app/ios/Runner/Info.plist`

Tức là **dev chạy khác với bản build ra** — dễ sinh bug UI chỉ xuất hiện ở
production mà local không tái hiện được. Nên chốt một chính sách và áp dụng nhất
quán. Tôi chưa thay đổi gì ở đây vì cần bạn quyết định.

---

## P2 — Nợ kỹ thuật, nên xử lý nhưng không gấp

### 9. Pattern `static late` gây lỗi runtime — đã từng xảy ra thật

**Đã kiểm chứng:** đọc code.

| File:dòng | Field | Có khởi tạo sẵn? |
|---|---|---|
| `app/lib/resource/styles/app_colors.dart:15` | `static late AppColors current` | **KHÔNG** |
| `app/lib/resource/dimens/app_dimen.dart:13` | `static late AppDimen current` | **KHÔNG** |
| `app/lib/resource/styles/app_themes.dart:38` | `currentAppThemeType` | có |
| `shared/.../env_constants.dart:10,12,13` | `flavor`, `appBasicAuth*` | có |

Hai field đầu là nguồn của `LateInitializationError` mà dự án **đã gặp thật**.
Chúng chỉ được gán khi `AppColors.of(context)` / `AppDimen.of(context)` được gọi.
Bất kỳ widget nào build trước thời điểm đó — splash, error screen, hoặc **bất kỳ
widget test nào** — sẽ crash.

Đáng chú ý: extension `.responsive()` và `.toResponsive` trong `app_dimen.dart`
truy cập `AppDimen.current` **trực tiếp**, nên lỗi rất dễ tái diễn khi thêm màn
hình mới.

**Đề xuất (theo thứ tự ưu tiên):**
1. Cho `AppDimen.current` và `AppColors.current` một **giá trị mặc định** thay vì
   `late` — biến nó thành `static AppDimen current = <default>`. Đây là cách ít
   xâm lấn nhất và diệt hẳn class lỗi này.
2. Xa hơn: bỏ hẳn singleton tĩnh, chuyển sang `InheritedWidget`/`Theme extension`
   để giá trị luôn đến từ context. Sạch hơn nhưng phải sửa nhiều điểm gọi.
3. Bỏ `late` dư thừa ở 4 field còn lại (chúng có initializer nên `late` vô nghĩa).

---

### 10. Test suite gần như không tồn tại

**Đã kiểm chứng:** đếm file + chạy `flutter test` ở `data`.

| Module | File test | Nội dung |
|---|---|---|
| `app` | `test/app_test.dart` | stub rỗng (5 dòng) |
| `domain` | `test/domain_test.dart` | stub rỗng |
| `shared` | `test/shared_test.dart` | stub rỗng |
| `resources` | `test/resources_test.dart` | stub rỗng |
| `data` | `test/repository/.../app_api_service_test.dart` | **test thật duy nhất** |

Và test thật duy nhất đó **hiện không compile được** (mục 3).

Hệ quả: `melos run test` xanh **không nói lên điều gì**. Toàn bộ đợt nâng cấp vừa
rồi không có lưới an toàn nào — đó là lý do phải build APK thủ công để kiểm chứng.

Thêm nữa, `mocktail` vừa nhảy `0.3.0 → 1.0.3` (major). Test hiện tại stub bằng
**giá trị đối số cụ thể** trên một generic method có tham số hàm
(`decoder: AuthResponseData.fromJson`) và **không có `registerFallbackValue`** —
đây đúng là pattern dễ ngừng match ở mocktail 1.x. *Chưa kiểm chứng được vì test
chưa compile; cần sửa mục 3 trước rồi chạy lại.*

**Đề xuất:**
1. Sửa mục 3 để test compile được, rồi chạy và đánh giá thực tế mocktail 1.x.
2. Đặt mục tiêu tối thiểu: mỗi module có ít nhất 1 test thật cho phần lõi
   (`domain`: use case; `data`: repository/mapper; `app`: 1 widget test cho luồng
   điều hướng).
3. Ưu tiên cao nhất: **widget test cho luồng onboarding/routing**, vì `auto_route`
   vừa nhảy 6→7 và đây là chỗ dễ vỡ runtime nhất.

---

### 11. API deprecated sẽ vỡ ở lần nâng Flutter tới

**Đã kiểm chứng:** `flutter analyze lib/src/utils/device_utils.dart`.

`shared/lib/src/utils/device_utils.dart:39`:
```dart
final data = MediaQueryData.fromWindow(WidgetsBinding.instance.window);
```

Cả `MediaQueryData.fromWindow` và `WidgetsBinding.instance.window` đều deprecated
(từ v3.7). **Hiện tại chỉ là cảnh báo `info`, không phải lỗi** — app vẫn build và
chạy bình thường.

> Tôi nhấn mạnh điểm này vì dễ bị báo sai thành "compile error". Đã xác minh: chỉ
> là deprecation.

Nhưng chúng nằm trong lộ trình bị xoá. Khó ở chỗ `_getDeviceType()` là static
method không có `BuildContext`, nên sửa cần đổi sang `PlatformDispatcher` hoặc
truyền context vào.

**Đề xuất:** Chuyển sang
`PlatformDispatcher.instance.views.first` (không cần context), hoặc refactor để
nhận `BuildContext` và dùng `MediaQueryData.fromView(View.of(context))`.
Nên làm **trước** lần nâng Flutter tiếp theo.

---

### 12. Gỡ 3 `dependency_overrides` đang phải giữ

**Đã kiểm chứng:** xem `UPGRADE_PLAN.md` và log resolve.

```yaml
win32: 5.5.4                   # 5.13+ lỗi FFI trên Dart 3.6; 5.14+ cần Dart 3.7
flutter_gen_core: 5.4.0        # 5.9+ cần dart_style 3.x (Dart 3.7+)
frontend_server_client: 4.0.0  # 3.2.0 tìm snapshot JIT đã bị xoá
```

Cả ba đều bị kẹt bởi **Dart 3.6**. Khi nâng lên Flutter 3.29+ (Dart 3.7) thì thử
gỡ đồng thời cả ba — đừng gỡ lẻ từng cái vì chúng liên quan nhau.

---

### 13. Dọn 100+ cảnh báo lint

**Đã kiểm chứng:** `flutter analyze` từng module.

| Module | Issues | Errors |
|---|---|---|
| `app` | 112 | 0 |
| `domain` | 48 | 0 |
| `data` | 41 | 0 |
| `shared` | 29 | 0 |
| `resources` | — | không resolve được (mục 2) |

Không có lỗi thật, chủ yếu `unused_import`, `prefer_const_constructors`,
`unnecessary_this`.

**Đề xuất:** `dart fix --apply` xử lý được phần lớn một cách tự động. Nên làm
thành **một commit riêng** để không lẫn với thay đổi logic, và làm **sau** khi
các mục P0 đã xong (tránh review nhiễu).

---

### 14. Vài điểm dọn dẹp nhỏ

- `melos.yaml:6` — khai báo package `initializer/**`, **thư mục không tồn tại**.
- `makefile:176` — gọi `python3 tools/generate_file.py`, file không có trong `tools/`.
- `data/test/.../app_api_service_test.dart:20` — `MockMockApiClient` khai báo
  nhưng không dùng.
- Tên file `makefile` viết thường (không phải `Makefile`) — hoạt động trên macOS
  nhưng dễ gây lẫn trên hệ thống phân biệt hoa/thường.

---

## Thứ tự thực hiện đề xuất

Làm theo thứ tự này để mỗi bước đều có thể kiểm chứng được ngay:

| # | Việc | Mục | Lý do làm trước |
|---|---|---|---|
| 1 | Thêm override `win32` cho domain/data/shared | 3 | Mở khoá khả năng chạy test |
| 2 | Gỡ `dart_code_metrics` khỏi `resources` | 2 | Mở khoá `melos bootstrap` / CI |
| 3 | Sửa `build_and_run_app.sh` (tách run/build) | 1 | Trả lại `make build_*` |
| 4 | Chạy & sửa test `data` (mocktail 1.x) | 10 | Có lưới an toàn tối thiểu |
| 5 | Dọn script melos hỏng (metrics, format) | 4, 5, 6 | Ổn định tooling |
| 6 | Kiểm chứng + sửa cấu hình iOS | 8 | Nền tảng chưa từng test |
| 7 | Sửa `static late` → có default | 9 | Diệt class lỗi runtime đã gặp |
| 8 | Thống nhất lint config | 7 | Chất lượng code dài hạn |
| 9 | `dart fix --apply` | 13 | Dọn cuối, commit riêng |
| 10 | Sửa `device_utils` deprecated | 11 | Trước lần nâng Flutter tới |

> **Khuyến nghị:** Làm mục 1-3 sớm vì chúng đang chặn công việc hàng ngày của cả
> team. Mục 4 nên làm ngay sau, vì không có test thì mọi thay đổi tiếp theo đều
> là "sửa mù".

---

## Ghi chú về độ tin cậy của tài liệu này

Để bạn biết chỗ nào chắc, chỗ nào cần xác nhận thêm:

**Đã kiểm chứng bằng cách chạy lệnh thật:**
mục 1 (`flutter build apk --hot` → lỗi; `flutter run --observatory-port` → OK),
2 (`flutter pub get`), 3 (`flutter test` + đọc `pubspec.lock` cả 4 module),
11 (`flutter analyze`), 13 (`flutter analyze` từng module).

**Đã từng báo sai và đã đính chính:**
- Mục 1: `--observatory-port` **không** bị xoá, `make run_dev` **không** hỏng.
- Mục 11: `MediaQueryData.fromWindow` **không** phải compile error, chỉ deprecated.

Cả hai lần sai đều do suy luận từ tài liệu/thói quen thay vì chạy lệnh xác minh.
Bài học: với claim kiểu "API đã bị xoá", luôn chạy thử lệnh thật trước khi kết luận.

**Kiểm chứng bằng đọc file cấu hình (chưa chạy thử):**
mục 4, 5, 6, 7, 8, 9, 14.

**Chưa kiểm chứng được, cần làm sau:**
- Tác động thật của `mocktail` 1.x (mục 10) — phải sửa mục 3 trước.
- iOS build có thực sự hỏng hay không (mục 8) — cần chạy `flutter build ios`.
