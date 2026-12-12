# Quy trình làm việc nhiều dự án trên một gốc code

> Repo này dùng **một gốc `main`**, mỗi dự án là **một nhánh** tách ra từ đó
> (`projects/aiWallet`, `projects/lucky_wheels`, …).
>
> Mô hình này tiết kiệm công bảo trì hạ tầng, nhưng có một cái bẫy lớn: **file
> sinh tự động không đi theo nhánh**. Tài liệu này giải thích bẫy đó và quy trình
> để không bị vướng.

---

## 1. Bẫy chính: file generated không theo nhánh

### Chuyện gì xảy ra

Các file do `build_runner` sinh ra bị `.gitignore`:

```
*.g.dart   *.freezed.dart   *.gr.dart   *.config.dart
```

Git không quản lý chúng → khi bạn `git checkout` sang nhánh khác, **chúng nằm lại
trong thư mục làm việc**, trong khi file nguồn đã đổi theo nhánh mới.

Kết quả: file generated trở thành **"mồ côi"** (orphan) — tồn tại nhưng không còn
file nguồn. Analyzer báo lỗi hàng loạt ở chỗ trông như vô can.

### Đã xảy ra thật trong repo này

| Tình huống | Hậu quả |
|---|---|
| `app_database.g.dart` còn sót, source Drift đã bị xoá | ~600 lỗi compile |
| 18 file `wheel*.freezed.dart` từ `lucky_wheels` còn sót khi sang `aiWallet` | 725 lỗi compile |
| Cache `.dart_tool/build` biên dịch bằng Dart SDK cũ | `Invalid kernel binary format version` |

Lỗi báo ra thường **không chỉ đúng nguyên nhân**. Ví dụ với cache cũ,
`build_runner` chỉ nói `Failed to precompile build script` — không hé lộ gì thêm.

---

## 2. Quy trình chuẩn mỗi khi đổi nhánh

### Cách ngắn — dùng một lệnh

```bash
git checkout projects/aiWallet
make switch
```

`make switch` làm tuần tự:

1. `python3 tools/clean_orphans.py --apply --with-cache`
   → xoá file generated mồ côi + cache `.dart_tool/build`
2. `melos bootstrap` → cài lại dependency cho cả 5 module
3. `melos run l10n` → sinh lại class `S` từ `.arb` của nhánh này
4. `melos run force_build_all` → sinh lại toàn bộ code

Sau đó kiểm tra:

```bash
make analyze     # kỳ vọng: 0 error
make test
make run_dev
```

### Nếu muốn xem trước khi xoá

```bash
make check_orphans          # chỉ liệt kê, không xoá
```

Hoặc gọi thẳng script với các cờ:

```bash
python3 tools/clean_orphans.py                      # dry-run
python3 tools/clean_orphans.py --apply              # xoá file mồ côi
python3 tools/clean_orphans.py --apply --with-cache # kèm cache build
```

### Vì sao không bỏ bước nào được

| Bước | Bỏ qua thì bị gì |
|---|---|
| Dọn mồ côi | Hàng trăm lỗi compile vô lý |
| Xoá cache build | `Invalid kernel binary format version` |
| `bootstrap` | Thiếu package của nhánh mới, hoặc `pubspec_overrides` lệch |
| `l10n` | `The getter 'xxx' isn't defined for the type 'S'` |
| `force_build_all_seq` | Thiếu `.freezed.dart` / `.config.dart`, hoặc còn file **stale** (ví dụ `di.config.dart` trỏ tới màn hình của nhánh khác) |

> **Vì sao bước cuối phải TUẦN TỰ** (`force_build_all_seq`, concurrency 1):
> ngay sau khi xoá cache, nếu để melos chạy 5 module song song thì chúng cùng
> biên dịch build script và tranh chấp nhau → `FAILED` ngẫu nhiên ở 1-2 module.
> Đã gặp thật; chạy tuần tự thì hết.

> **Lưu ý về file "stale" (cũ, không phải mồ côi):** `di.config.dart` và
> `app_router.gr.dart` có file nguồn tồn tại nên script dọn mồ côi **không bắt**,
> nhưng nội dung vẫn trỏ tới màn hình của nhánh cũ. Chỉ `force_build_*` mới sinh
> lại đúng. Đây là lý do không được bỏ bước này.

---

## 2b. melos: cài LOCAL, không dùng global

Trước đây melos được cài bằng `dart pub global activate melos 2.8.0`. Sau khi nâng
Dart lên 3.6.2, bản global đó **hỏng** và — nguy hiểm nhất — **fail im lặng**:

```
The current activation of `melos` cannot resolve to the same set of dependencies.
Try reactivating the package.
```

Hậu quả: `make analyze`, `make test`, `make switch`, `make build_all` đều
**không thực sự chạy** nhưng trông như bình thường. Tôi đã bị nhầm một lần vì
điều này: `make switch` báo xong nhưng vẫn còn lỗi, vì các bước melos bên trong
chưa hề thực thi.

### Cách đã sửa

1. Thêm `pubspec.yaml` ở **gốc workspace** (cạnh `melos.yaml`) khai báo
   `melos: 6.3.2` trong `dev_dependencies`. Từ melos 3.0.0, đây là cách cài
   bắt buộc.
2. Makefile gọi qua biến `MELOS := CI=true dart run melos`, không gọi melos global.
3. Bỏ tiền tố `dart pub global run melos` khỏi 41 script trong `melos.yaml`
   (chúng gọi lồng vào bản global đã hỏng).

### Vì sao cần `CI=true`

melos 6 hỏi tương tác "có muốn update melos không?" và **crash** khi không có TTY:

```
StdinException: Error getting terminal echo mode
```

Code melos có `if (utils.isCI) return;` nên đặt `CI=true` là bỏ qua prompt.

### Version melos dùng được

| Bản | SDK yêu cầu | Dùng được với Dart 3.6.2? |
|---|---|---|
| 2.x, 3.x | `<3.0.0` | Không |
| **6.3.2** | `>=3.2.0` | **Có — đang dùng** |
| 8.9.0 | `^3.9.0` | Không (quá mới) |

### Nếu gặp lại lỗi melos

```bash
dart pub get          # ở gốc mobile/, cài lại melos local
make -n switch        # kiểm tra lệnh sinh ra có đúng `dart run melos`
```

---

## 3. File generated nào KHÔNG được xoá

Có generator sinh file **không theo cặp 1-1** với file nguồn. Xoá là vỡ build.
Script đã tự loại trừ, nhưng cần biết để không xoá tay:

| File | Vì sao giữ |
|---|---|
| `objectbox.g.dart` | ObjectBox sinh từ annotation của các entity, không có `objectbox.dart` |
| `*.gen.dart` (`assets.gen.dart`, `fonts.gen.dart`) | flutter_gen sinh từ assets/fonts |

Danh sách này nằm ở `KEEP_ALWAYS` trong `tools/clean_orphans.py` — thêm vào đó
nếu về sau dùng generator tương tự.

---

## 4. Đưa nâng cấp từ `main` xuống các nhánh dự án

Khi `main` có thay đổi hạ tầng (nâng Flutter, sửa script, thêm widget chung):

```bash
git checkout projects/<du_an>
git merge main
# resolve conflict nếu có (xem mục 5)
make switch
make analyze && make test
```

**Chiều merge:** luôn `main` → nhánh dự án. Đừng merge code đặc thù dự án lên
`main`; `main` chỉ nên chứa hạ tầng dùng chung.

---

## 5. Kinh nghiệm resolve conflict giữa main và nhánh dự án

Rút ra từ lần merge thật vào cả hai nhánh.

### 5.1 File hay conflict nhất

| File | Lý do |
|---|---|
| `app/pubspec.yaml` | Mỗi dự án thêm package riêng |
| `app/android/**/build.gradle`, `gradle-wrapper.properties` | Toolchain lệch nhau |
| `app/lib/app/my_app.dart` | Dự án hay đổi cấu trúc khởi động |
| `app/lib/resource/styles/app_colors.dart` | Mỗi dự án có bộ màu riêng |
| `app/lib/shared_view/*`, `common_view/*` | Dự án sửa widget chung |
| `app/lib/ui/home/*` | Home luôn bị viết lại |

### 5.2 Nguyên tắc chọn bên

**Toolchain (Gradle/AGP/SDK): chọn bản MỚI HƠN, dù ở bên nào.**
`projects/aiWallet` đang có AGP 8.1.2 / Gradle 8.0 / compileSdk 35 — mới hơn
`main` (7.4.2 / 7.6.4 / 34). Lần merge đó đã giữ bản của nhánh, không hạ xuống.

**Code đặc thù dự án: giữ bên nhánh dự án.**
Ví dụ `my_app.dart` của `aiWallet` đã bỏ `auto_route`/`AppBloc` để dùng
`MaterialApp` + `AppShell`. Giữ nguyên kiến trúc đó, chỉ lấy các cải tiến nhỏ của
`main` (ví dụ cú pháp `super.key`).

**Version dependency: lấy bản mới của `main`, giữ package riêng của nhánh.**
Ví dụ: lấy `freezed: ^2.4.7` từ `main`, đồng thời giữ `drift_dev` (aiWallet) và
`colornames` (lucky_wheels).

**Nếu cả hai bên sửa cùng một lỗi: chọn bản xử lý tốt hơn.**
Cả `main` và `aiWallet` đều tự sửa `static late AppDimen.current`. Bản `main` suy
ra `screenType` qua `_getScreenType()` thay vì hardcode `ScreenType.mobile` — nên
chọn bản đó.

### 5.3 Lỗi thường gặp SAU khi resolve xong

Hết conflict marker **không có nghĩa là xong**. Danh sách đã gặp:

| Triệu chứng | Nguyên nhân | Xử lý |
|---|---|---|
| `Failed to precompile build script` ở module con | Thiếu override `frontend_server_client: 4.0.0` | Thêm vào `pubspec_overrides.yaml` của module đó |
| `UnmodifiableUint8ListView not found` | Thiếu override `win32: 5.5.4` | Như trên |
| `The getter 'xxx' isn't defined for the type 'S'` | Chưa sinh l10n | `make l10n` |
| Hàng trăm lỗi ở file `.freezed.dart` | File generated mồ côi | `make check_orphans` rồi `--apply` |
| `Undefined class` với entity/usecase | `dart fix` đã xoá import mà nhánh này cần | Thêm lại `import 'package:domain/domain.dart';` |
| `Undefined name 'defaultAppColor'` | Hai nhánh đặt tên hằng màu khác nhau | Sửa cho khớp tên của nhánh hiện tại |

**Ba override bắt buộc phải có ở MỌI module chạy build_runner**
(`app`, `domain`, `data`, `shared`):

```yaml
dependency_overrides:
  win32: 5.5.4
  frontend_server_client: 4.0.0
  # riêng app thêm:
  flutter_gen_core: 5.4.0
```

Lý do từng cái: xem `DEPENDENCIES.md` mục 3. Thiếu ở dù chỉ một module là
`build_runner` hoặc `flutter test` của module đó vỡ.

### 5.4 Thứ tự kiểm chứng sau merge

Làm đúng thứ tự này, vì bước sau phụ thuộc bước trước:

```bash
# 1. Hết conflict marker chưa
grep -rl '^<<<<<<<' --include='*.dart' --include='*.yaml' . | grep -v '/build/'

# 2. Dependency resolve được chưa (từ dưới lên)
for m in resources shared domain data app; do (cd $m && flutter pub get); done

# 3. l10n trước, vì app code phụ thuộc class S
cd resources && dart run intl_utils:generate && cd ..

# 4. Dọn mồ côi + sinh lại code
python3 tools/clean_orphans.py --apply --with-cache
for m in shared domain data app; do (cd $m && dart run build_runner build --delete-conflicting-outputs); done

# 5. Giờ mới analyze cho ra kết quả đúng
make analyze

# 6. Test + build
make test
cd app && flutter build apk --flavor develop --debug
```

Bước 3 phải **trước** bước 5, nếu không analyze sẽ báo một loạt lỗi `S` gây nhiễu.

---

## 6. Tạo dự án mới từ `main`

```bash
git checkout main && git pull
git checkout -b projects/<ten_du_an>

# Đổi định danh: xem trước rồi mới ghi
make bundle_preview id=vn.com.myapp.app name="My App"
make bundle         id=vn.com.myapp.app name="My App"

# Icon + splash (sửa file yaml cấu hình trước)
make update_app_icon
make update_splash

make switch
make run_dev
```

`make bundle` sửa những gì — xem `tools/new_bundle.py` hoặc `CONVENTIONS.md` mục 8.

---

## 7. Push

Các nhánh `main` và `projects/*` đều là nhánh chung. Không force-push.

```bash
git push origin projects/<ten_du_an>
```

Nếu team dùng pull request trên GitHub, đẩy nhánh rồi tạo PR thay vì push thẳng
vào `main`.

---

## 8. Tóm tắt một trang

```bash
# Đổi nhánh
git checkout <branch> && make switch

# Kiểm tra mồ côi (không xoá)
make check_orphans

# Lấy nâng cấp từ main
git checkout projects/<x> && git merge main && make switch

# Dự án mới
git checkout -b projects/<x>
make bundle id=<bundle.id> name="<Ten>"
make switch
```

**Ghi nhớ một điều:** đổi nhánh xong thì chạy `make switch`. Phần lớn lỗi "vô lý"
sau khi checkout đều do bỏ bước này.
