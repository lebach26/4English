# Ghi chú dependencies — aiWallet

> **Mục đích:** Giải thích từng dependency đã bị gỡ / bị ghim / được nâng trong
> đợt nâng cấp toolchain, kèm **tác động khi gỡ** và **phương án thay thế**.
>
> Tài liệu này để trả lời câu hỏi: *"Cái này dùng làm gì? Gỡ ra thì mất gì?
> Thay bằng gì được?"*
>
> Liên quan: `UPGRADE_PLAN.md` (đã làm gì), `CODEBASE_IMPROVEMENTS.md` (cần sửa gì).

---

## Bối cảnh version hiện tại

| | Version |
|---|---|
| Flutter | 3.27.4 |
| Dart | 3.6.2 |
| `analyzer` (app) | **5.13.0** — bị ghim qua `auto_route_generator 7.3.2` |
| `analyzer` (domain/data/shared) | 6.11.0 |

> **Lưu ý quan trọng:** `analyzer` trong module `app` **vẫn là 5.13.0** dù đã gỡ
> override, vì chuỗi generator (`auto_route_generator`) kéo nó xuống.
> Đã kiểm chứng: `flutter pub deps` → `auto_route_generator 7.3.2 → analyzer 5.13.0`.
> Điều này giới hạn việc chọn công cụ lint cho module `app` (xem mục 1).

---

## 1. `dart_code_metrics` — ĐÃ GỠ (còn sót ở `resources`)

### Dùng để làm gì

Công cụ phân tích tĩnh, **không phải dependency runtime** — chỉ là `dev_dependency`.
Trong dự án này nó được dùng qua 8 script melos:

| Chức năng | Script | Dùng để |
|---|---|---|
| `metrics analyze lib` | `melos.yaml:133,137,141,145,149` | Đo độ phức tạp code (cyclomatic complexity, số dòng hàm, độ sâu lồng nhau) |
| `check-unused-files lib` | `melos.yaml:185` | Tìm file Dart không được import ở đâu cả |
| `check-unused-l10n lib -p ^S$` | `melos.yaml:205,209` | Tìm key dịch (l10n) khai báo nhưng không dùng |

Ngoài ra `README.md:14` giới thiệu nó là công cụ lint của dự án.

**Đã kiểm chứng:** nó **không** được khai báo làm analyzer plugin trong bất kỳ
`analysis_options.yaml` nào. Nghĩa là nó không ảnh hưởng `flutter analyze` hay
gạch đỏ trong IDE — chỉ chạy khi gọi script thủ công.

### Tại sao phải gỡ

**Đã kiểm chứng:** `flutter pub get` trong `resources/` → `Failed to update packages`.

`dart_code_metrics 5.7.6` ghim `analyzer >=5.1.0 <5.14.0`, còn `intl_utils ^2.8.7`
(dùng sinh code l10n) cần `analyzer ^6.0.0`. Hai ràng buộc loại trừ nhau → module
`resources` không resolve được.

Thêm nữa, bản free của package này **đã bị khai tử từ 16/07/2023**. Repo gốc
`dart-code-checker/dart-code-metrics` đã archive, read-only. Tác giả chuyển sang
sản phẩm thương mại DCM ([dcm.dev](https://dcm.dev/)) — thu phí theo tháng.
*(Nội dung đã được diễn giải lại để tuân thủ giới hạn bản quyền.)*

### Gỡ ra thì mất gì

| Mất | Mức ảnh hưởng | Ghi chú |
|---|---|---|
| Đo complexity code | Thấp | Chưa thấy dấu hiệu team dùng thường xuyên (không có config ngưỡng nào trong repo) |
| Tìm file không dùng | **Trung bình** | Hữu ích thật, nhất là repo này đã có tiền lệ file mồ côi (`app_database.g.dart` từng gây ~600 lỗi) |
| Tìm l10n key không dùng | Thấp–TB | Hữu ích khi dự án nhiều ngôn ngữ |
| `make lint`, `make format_lint` | — | **Đang hỏng sẵn rồi** vì gọi script metrics |

**Không ảnh hưởng gì tới:** app chạy, build APK/IPA, `flutter analyze`, code
generation. Đây thuần là công cụ dev.

### Thay thế bằng gì

**Đã tra cứu và kiểm chứng ràng buộc version:**

| Phương án | Version | Ràng buộc | Kết luận cho dự án này |
|---|---|---|---|
| `dart_code_linter` (fork Bancolombia) | 4.4.0 (mới nhất, 18/09/2026) | `analyzer >=10.0.0` | ✗ Quá mới — cần Dart mới hơn 3.6.2 |
| `dart_code_linter` | **2.0.0** | `analyzer ^6.0.0`, sdk `>=3.0.0` | ✓ Khớp `domain`/`data`/`shared`<br>✗ **Không khớp `app`** (analyzer 5.13.0) |
| DCM (`dcm.dev`) | thương mại | — | Trả phí; cân nhắc nếu team cần nghiêm túc |
| Không thay, chỉ dùng `flutter_lints` | 3.0.1 (đang dùng) | — | ✓ Đơn giản nhất |

**Đề xuất của tôi:** Gỡ hẳn, **chưa thay thế ngay**. Lý do:

1. Việc cấp bách là mở khoá `pub get` cho `resources` — gỡ là xong.
2. `dart_code_linter 2.0.0` chỉ cài được ở 3/4 module (module `app` vướng analyzer
   5.13.0 qua `auto_route_generator`) → cài lệch sẽ gây nhầm lẫn.
3. Phần lớn giá trị thực dụng (tìm file không dùng) có thể thay tạm bằng:
   ```bash
   dart analyze          # đã báo unused_import, unused_field, unused_element
   dart fix --apply      # tự sửa phần lớn
   ```
4. Khi nào nâng lên Dart 3.7+ và gỡ được các override (mục 3), lúc đó analyzer sẽ
   đồng bộ 6.x+ ở cả 5 module → cài `dart_code_linter` một lần cho gọn.

**Cần dọn kèm khi gỡ:** `melos.yaml` (8 script), `makefile:55-68,164-165`,
`tools/dart_code_metrics.sh`, và dòng giới thiệu ở `README.md:14`.

---

## 2. Các `dependency_overrides` ĐÃ GỠ — tác động thực tế

Đây là các override "vá" từ thời Dart 2.17, đã gỡ trong đợt nâng cấp.

**Đã kiểm chứng** bằng cách so `pubspec.lock.backup` (trước) với `pubspec.lock` (sau):

| Package | Trước | Sau | Thực tế thay đổi? |
|---|---|---|---|
| `analyzer` | 5.13.0 | 5.13.0 | **Không** — vẫn bị generator ghim |
| `sqflite` | 2.3.2 | 2.3.2 | **Không** — resolver tự chọn đúng bản đó |
| `url_launcher_ios` | 6.3.1 | 6.3.1 | **Không** |
| `dart_style` | 2.2.5 | 2.3.2 | Có, nâng nhẹ |
| `build_resolvers` | 2.0.9 | 2.4.2 | Có, nâng đáng kể |

**Kết luận:** 3/5 override đó **hoàn toàn vô nghĩa** — chúng ghim đúng version mà
resolver vốn đã tự chọn. Gỡ đi không đổi gì, chỉ làm pubspec sạch hơn.

Hai override `dart_style` và `build_resolvers` mới thực sự đang giữ version cũ, và
việc gỡ chúng là **điều kiện cần** để nhóm code generation hoạt động với Dart 3.6.

> **Bài học:** `dependency_overrides` tích tụ theo thời gian và phần lớn thành rác.
> Nên định kỳ thử gỡ từng cái + `pub get` để xem còn cần thật không.

---

## 3. Ba `dependency_overrides` ĐANG PHẢI GIỮ

Cả ba nằm ở `app/pubspec_overrides.yaml`. Đây **không phải** lựa chọn thiết kế —
là ràng buộc bắt buộc do đang ở Dart 3.6.2.

### 3.1 `win32: 5.5.4`

**Dùng để làm gì:** Binding Win32 API. **Chỉ dùng cho Windows desktop.** Dự án
này build Android/iOS nên nó hoàn toàn không cần thiết về mặt chức năng — nhưng bị
kéo vào làm transitive dependency (qua `path_provider`, `package_info_plus`…) và
**vẫn bị compile**, nên version sai là vỡ build.

**Tại sao ghim 5.5.4:**

| Version | Vấn đề | Đã kiểm chứng |
|---|---|---|
| 5.0.9 | Dùng `UnmodifiableUint8ListView` — API bị xoá ở Dart 3.4+ | ✓ `flutter test` ở `data` lỗi compile |
| 5.5.4 | Hoạt động tốt | ✓ build APK thành công |
| 5.13.0 | Lỗi FFI: `Field 'PhyCounters' must have exactly one 'Array' annotation` | ✓ build APK lỗi |
| ≥5.14.0 | Yêu cầu Dart `>=3.7.0` | ✓ `pub get` từ chối |

Tức là **chỉ có một khoảng hẹp** dùng được với Dart 3.6.2.

**Gỡ ra thì sao:** Build vỡ ngay. Không thể gỡ khi còn ở Dart 3.6.

**Thay thế:** Không có — đây là transitive dependency của plugin chính thức, không
chọn được package khác. Cách duy nhất để thoát là **nâng Dart lên 3.7+** rồi dùng
`win32 ^5.14`.

> ⚠️ **Hiện đang thiếu ở 3 module:** `domain`, `data`, `shared` vẫn ở `win32 5.0.9`
> → `flutter test` hỏng. Xem `CODEBASE_IMPROVEMENTS.md` mục 3.

### 3.2 `flutter_gen_core: 5.4.0`

**Dùng để làm gì:** Thư viện lõi của `flutter_gen_runner` — sinh class truy cập
asset/font type-safe (`app/lib/resource/generated/assets.gen.dart`,
`fonts.gen.dart`). Nhờ nó mới viết được `Assets.images.xxx` thay vì chuỗi đường dẫn.

**Tại sao ghim:** Bản ≥5.9.0 dùng `DartFormatter.latestLanguageVersion` — API chỉ
có ở `dart_style` 3.x, mà `dart_style` 3.x cần Dart 3.7+.

**Đã kiểm chứng:** `dart compile kernel` báo
`Member not found: 'latestLanguageVersion'` tại `flutter_gen_core-5.9.0`.

**Gỡ ra thì sao:** `build_runner` không precompile được → **không chạy được code
generation nào cả** (kể cả freezed, injectable, auto_route).

**Thay thế:**
- Ngắn hạn: giữ ghim. Không mất chức năng gì vì 5.4.0 vẫn sinh code đủ dùng.
- Dài hạn: nâng Dart 3.7+ rồi bỏ ghim.
- Nếu muốn bỏ hẳn `flutter_gen`: có thể thay bằng viết tay constant đường dẫn
  asset, nhưng mất type-safety và phải sửa mọi nơi gọi `Assets.*` — không đáng.

### 3.3 `frontend_server_client: 4.0.0`

**Dùng để làm gì:** Client giao tiếp với `frontend_server` của Dart — `build_runner`
dùng nó để **biên dịch tăng dần (incremental compile)** build script.

**Tại sao ghim:** Đây là nút thắt mất nhiều thời gian nhất của cả đợt nâng cấp.

Bản 3.2.0 tìm file `frontend_server.dart.snapshot` (dạng JIT). Nhưng SDK hiện tại
chỉ có `frontend_server_aot.dart.snapshot` (dạng AOT).

**Đã kiểm chứng:**
```
Could not find a command named ".../snapshots/frontend_server.dart.snapshot"
```
Và khi thử symlink sang bản AOT:
```
... is an AOT snapshot and should be run with 'dartaotruntime'
```
→ Chỉ `frontend_server_client 4.0.0` mới xử lý đúng snapshot AOT.

**Gỡ ra thì sao:** `build_runner` báo `Failed to precompile build script` →
**không chạy được code generation**. Lưu ý: thông báo lỗi này **không** nêu nguyên
nhân thật, rất dễ mất hàng giờ mò.

**Thay thế:** Không có. Đây là hạ tầng của `build_runner`.

> **Ghi chú:** Nâng Flutter từ 3.24.5 lên 3.27.4 **không** giải quyết vấn đề này —
> tôi đã thử. Chỉ override package mới được.

---

## 4. Các package ĐÃ NÂNG có breaking change

Những cái này đã nâng xong và build xanh, nhưng **chưa test runtime** — ghi lại để
biết chỗ nào cần để ý khi test.

| Package | Trước → Sau | Breaking gì | Đã sửa gì | Rủi ro còn lại |
|---|---|---|---|---|
| `auto_route` | 6.0.3 → 7.9.2 | `delegate()` bỏ tham số `initialRoutes` | Chuyển sang `deepLinkBuilder` trả `DeepLink(routes)` trong `my_app.dart` | **CAO** — routing là chỗ dễ vỡ runtime nhất, phải test luồng khởi động |
| `mocktail` | 0.3.0 → 1.0.3 | Siết chặt khớp đối số, cần `registerFallbackValue` cho type tuỳ biến | Chưa sửa | **CAO** — test `data` hiện chưa compile nên chưa biết vỡ tới đâu |
| `flutter_svg` | 1.1.6 → 2.0.9 | Bỏ tham số `color`, thay bằng `colorFilter` | Không cần sửa tay — `assets.gen.dart` do `flutter_gen` sinh lại | Thấp (analyze 0 error) |
| `infinite_scroll_pagination` | 3.2.0 → 4.0.0 | Bản 3.2.0 dùng `TextTheme.headline6` (đã bị xoá) | Nâng version là hết | Thấp |
| `intl` | 0.18 → 0.19 | Flutter 3.27 ghim `intl 0.19` qua `flutter_localizations` | Nâng ở `resources`, `domain`, `shared` | Thấp |
| `flutter_lints` | 2.0.1 → 3.0.1 | Thêm rule mới → nhiều cảnh báo hơn | Chưa dọn | Không chặn (0 error) |
| `meta` | 1.10.0 → ^1.15.0 | `flutter_test` yêu cầu 1.15.0 | Nới constraint ở `domain` | Không |
| `freezed` | 2.1.1 → 2.4.7 | Trong cùng major, tương thích ngược | Sinh lại code | Thấp |
| `injectable` | 2.1.2 → 2.3.2 | Trong cùng major | Sinh lại code | Thấp |
| `flutter_chat_ui` | 1.6.8 → 1.6.12 | 1.6.8 ghim `intl ^0.18` → chặn nâng `intl` | Nâng version | Thấp |

---

## 5. Bảng tra nhanh: cái gì chặn cái gì

Sơ đồ ràng buộc để hiểu tại sao không nâng lẻ được:

```
Dart 3.6.2
  ├── chặn win32 ≥5.14        → phải ghim win32 5.5.4
  ├── chặn dart_style 3.x     → chặn flutter_gen_core ≥5.9
  └── chặn dart_code_linter 4.x (cần analyzer ≥10)

auto_route_generator 7.3.2
  └── ghim analyzer 5.13.0 (module app)
        └── chặn dart_code_linter 2.0.0 (cần analyzer ^6) ở module app

dart_code_metrics 5.7.6
  └── ghim analyzer <5.14
        └── xung đột intl_utils (cần analyzer ^6)  ← làm hỏng module resources
```

**Điểm mấu chốt:** Muốn thoát phần lớn ràng buộc trên, đường đi là **nâng Dart lên
3.7+**. Khi đó gỡ được cả 3 override và mở đường cho công cụ lint mới.

---

## 6. Khuyến nghị

**Làm ngay (mở khoá công việc đang tắc):**
1. Gỡ `dart_code_metrics` khỏi `resources/pubspec.yaml` → sửa `pub get` hỏng.
2. Thêm `win32: 5.5.4` vào overrides của `domain`, `data`, `shared` → sửa test hỏng.
3. Dọn 8 script melos + `makefile` + `tools/dart_code_metrics.sh` cho khỏi target chết.

**Chưa làm, chờ nâng Dart 3.7+:**
4. Gỡ đồng thời 3 override (`win32`, `flutter_gen_core`, `frontend_server_client`).
   Đừng gỡ lẻ — chúng liên quan nhau.
5. Cài lại công cụ lint (`dart_code_linter` hoặc DCM) một lần cho cả 5 module.

**Cải thiện cách quản lý dependency:**
6. Hiện `win32` bị khai báo lặp ở nhiều `pubspec_overrides.yaml` — đó chính là lý
   do tôi bỏ sót 3 module. Nên gom override dùng chung về **một chỗ** do melos quản
   lý, thay vì rải mỗi module một bản.
7. Định kỳ thử gỡ từng `dependency_overrides` rồi `pub get` — như mục 2 cho thấy,
   phần lớn chúng là rác tích tụ.

---

## Ghi chú về độ tin cậy

**Đã kiểm chứng bằng lệnh thật:**
- Xung đột `dart_code_metrics` ↔ `intl_utils`: chạy `flutter pub get` ở `resources`.
- `win32` 5.0.9 vỡ: chạy `flutter test` ở `data`.
- `win32` 5.13.0 vỡ / ≥5.14 bị từ chối: chạy `flutter build apk` và `pub get`.
- `flutter_gen_core` 5.9.0 vỡ: `dart compile kernel`.
- `frontend_server_client` 3.2.0 vỡ: `build_runner` + thử symlink.
- Tác động gỡ 5 override cũ: so `pubspec.lock.backup` với `pubspec.lock`.
- Version `analyzer` mỗi module + thủ phạm ghim: `pubspec.lock` + `flutter pub deps`.
- Ràng buộc `dart_code_linter` mọi version: pub.dev API.

**Tra cứu từ nguồn ngoài:**
- Tình trạng khai tử `dart_code_metrics`:
  [thông báo của tác giả](https://dcm.dev/blog/2023/06/06/announcing-dcm-free-version-sunset/),
  [repo đã archive](https://github.com/dart-code-checker/dart-code-metrics).
- Fork thay thế: [bancolombia/dart-code-linter](https://github.com/bancolombia/dart-code-linter).

**Chưa kiểm chứng:**
- Mức độ vỡ thật của `mocktail` 1.x (phải sửa `win32` trước mới chạy được test).
- Rủi ro runtime của `auto_route` 7 (cần chạy app và test luồng điều hướng).
