# Quy ước xây dựng dự án

> Tài liệu này ghi lại các quy ước đã được áp dụng thực tế trên hai nhánh dự án
> `projects/aiWallet` và `projects/lucky_wheels`, để các nhánh mới tách từ `main`
> có thể tham khảo và làm theo cho nhất quán.
>
> **Nguồn:** đọc trực tiếp code trên hai nhánh đó, không phải quy ước giả định.
> Chỗ nào hai nhánh làm khác nhau, tài liệu nêu rõ cả hai và khuyến nghị chọn cái nào.
>
> Liên quan: `BRANCH_WORKFLOW.md` (quy trình đổi nhánh), `DEPENDENCIES.md`,
> `.kiro/steering/structure.md` (cấu trúc module).

---

## 1. Sinh code tự động — đừng tạo file bằng tay

### 1.1 Tạo một feature mới

```bash
make create name="wallet_detail"
```

Chạy `tools/generate_file.py`, sinh ra đúng bộ khung một feature:

```
app/lib/ui/wallet_detail/
├── wallet_detail_page.dart          # @RoutePage, State extends BasePageState
└── bloc/
    ├── wallet_detail_bloc.dart      # @Injectable, extends BaseBloc
    ├── wallet_detail_event.dart     # extends BaseBlocEvent
    └── wallet_detail_state.dart     # extends BaseBlocState

domain/lib/src/usecase/wallet_detail_use_case.dart
                                     # @Injectable, extends BaseFutureUseCase
                                     # kèm Input/Output
```

Đồng thời **tự thêm dòng export** vào `domain/lib/domain.dart`, rồi chạy
`force_build_domain` + `force_build_app`.

**Quy tắc đặt tên đầu vào:** truyền `snake_case`. Script tự suy ra `PascalCase`
cho tên class (`wallet_detail` → `WalletDetail`).

### 1.2 Các lệnh sinh code khác

| Lệnh | Việc |
|---|---|
| `make build_all` | build_runner cho toàn bộ module |
| `make force_build_all` | như trên, kèm `--delete-conflicting-outputs` |
| `make watch_all` | build_runner watch |
| `make l10n` | sinh `S` class từ file `.arb` trong `resources` |
| `make update_app_icon` | sinh icon từ `app/app_icon/app-icon.yaml` |
| `make update_splash` | sinh splash từ `app/splash/splash.yaml` |

**Bắt buộc chạy lại code generation** sau khi sửa bất cứ thứ gì có
`@Injectable`, `@RoutePage`, `freezed`, hoặc file `.arb`.

**Tuyệt đối không sửa tay** các file: `*.g.dart`, `*.freezed.dart`, `*.gr.dart`,
`*.config.dart`, `*.mocks.dart`, và mọi thứ trong `generated/`.

---

## 2. Design system

Nhánh `aiWallet` đã xây một design system khá đầy đủ. Đây là mẫu nên theo.

### 2.1 Spacing — thang 4px, dùng tên semantic

`app/lib/resource/dimens/app_spacing.dart`

```dart
AppSpacing.xs    //  4px — khoảng cách nhỏ nhất (icon ↔ text)
AppSpacing.sm    //  8px — giữa các chip, item nhỏ
AppSpacing.md    // 12px — giữa các list item
AppSpacing.lg    // 16px — padding ngang của page
AppSpacing.xl    // 20px — padding trong của section
AppSpacing.xxl   // 24px — khoảng giữa các section
AppSpacing.xxxl  // 32px — ngăn cách lớn
AppSpacing.huge  // 48px — trước footer / sau header
```

Dùng `AppSpacing.*` thay vì số thô. Đừng viết `EdgeInsets.all(16)`.

### 2.2 Border radius

```dart
AppRadius.xs      //  4px — chip, tag
AppRadius.sm      //  8px — button nhỏ, input
AppRadius.md      // 12px — card, section
AppRadius.lg      // 16px — modal, bottom sheet
AppRadius.pill    // 20px — chip dạng viên thuốc
AppRadius.circle  // 999  — hình tròn
```

### 2.3 Icon size

```dart
AppIconSize.xs   // 16  — icon inline nhỏ
AppIconSize.sm   // 20  — icon trong list item
AppIconSize.md   // 24  — icon chuẩn (nav, action)
AppIconSize.lg   // 32  — icon category trong grid
AppIconSize.xl   // 48  — icon lớn nổi bật
AppIconSize.fab  // 56  — kích thước FAB
```

### 2.4 Màu — luôn qua `AppColors`

```dart
// Trong widget có context: dùng of(context) — nó cũng cập nhật current
final colors = AppColors.of(context);
Container(color: colors.primary);

// Ngoài context (hiếm): đọc current
AppColors.current.primary
```

`AppColors` là class immutable với 2 hằng `lightColor` / `darkColor`, mỗi hằng
khai báo đầy đủ bộ màu semantic:

```dart
primary, primaryLight, background, surface,
textPrimary, textSecondary, textHint, divider,
iconActive, iconInactive,
income, expense,              // đặc thù domain tài chính
error, success, warning,
primaryGradient
```

> **Khác biệt giữa 2 nhánh:** `main` đặt tên hằng là `defaultAppColor`/
> `darkThemeColor` với bộ màu tối giản; `aiWallet` đổi thành
> `lightColor`/`darkColor` với bộ màu semantic đầy đủ.
> **Khuyến nghị:** theo cách của `aiWallet` — tên rõ nghĩa và đủ dùng hơn.

**Quan trọng:** `AppColors.current` và `AppDimen.current` **không được dùng
`late`**. Chúng phải có giá trị mặc định, nếu không sẽ gây
`LateInitializationError` khi widget nào đó đọc trước lúc `of()` được gọi lần đầu
(đã xảy ra thật, xem `CODEBASE_IMPROVEMENTS.md` mục 9).

### 2.5 Typography — `AppTextStyles`

Quy ước đặt tên: `[ý nghĩa]([color override])`. Tất cả dùng font Inter, size
responsive.

```dart
AppTextStyles.headline()              // 28sp bold — tiêu đề màn hình
AppTextStyles.headlineLarge()         // 32sp bold
AppTextStyles.title()                 // 18–20sp semibold — tiêu đề section
AppTextStyles.body()                  // nội dung thường
AppTextStyles.bodyMedium()
AppTextStyles.bodyBold()
AppTextStyles.caption()               // phụ đề, mô tả
AppTextStyles.captionMedium()
AppTextStyles.label()
AppTextStyles.button()

// Override màu khi cần
AppTextStyles.body(color: colors.textSecondary)
```

Mọi style đều `merge` từ `_baseTextStyle` (đã set `fontFamily: 'Inter'`,
`letterSpacing`, `decoration: none`), nên không cần khai báo lại font.

### 2.6 Kích thước responsive

```dart
Dimens.d16.responsive()     // scale theo chiều rộng thiết bị
16.toResponsive             // extension trên num, tương đương
```

`Dimens` là bảng hằng `d0`…`dN` (số nguyên px theo design). `AppDimen` lo phần
quy đổi theo loại thiết bị (mobile / tablet / ultraTablet).

**Khi nào dùng gì:**
- Spacing, padding, radius → `AppSpacing` / `AppRadius` (số cố định, không scale)
- Chiều cao/rộng widget, font size → `Dimens.dX.responsive()`

---

## 3. Widget dùng chung

### 3.1 Vị trí đặt

| Thư mục | Dùng cho |
|---|---|
| `app/lib/common_view/` | Widget hạ tầng, dùng lại giữa các dự án (scaffold, paged view, shimmer, popup) |
| `app/lib/shared_view/` | Widget dùng chung trong phạm vi một dự án |

`aiWallet` nhóm thêm theo chức năng: `common_view/buttons/`,
`common_view/category/`, `common_view/date_picker/`, `common_view/numpad/`.
Cách này dễ tìm hơn khi số widget tăng — nên theo.

### 3.2 Quy ước viết component

Mẫu lấy từ `common_view/buttons/app_button.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app.dart';            // barrel — luôn import cái này

/// <Tên dự án> Design System — <Tên component>
///
/// <Mô tả ngắn 1 dòng>
/// Dùng cho: <ví dụ cụ thể>
class AppButton extends StatelessWidget {
  const AppButton({
    required this.text,             // required lên trước
    required this.onPressed,
    this.isLoading = false,         // optional có default
    this.isEnabled = true,
    this.icon,                      // optional nullable
    this.backgroundColor,           // cho phép override style
    this.textColor,
    this.width,
    this.height,
    super.key,                      // key xuống cuối
  });

  final String text;                // field khai báo sau constructor
  final VoidCallback? onPressed;
  // ...

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // fallback về design system khi không override
    final bgColor = backgroundColor ?? colors.primary;
    // ...
  }
}
```

Các điểm cần giữ:

1. **Doc comment** mở đầu bằng `/// <Dự án> Design System — <Tên>`, nêu rõ dùng ở đâu.
2. **Thứ tự tham số:** `required` → optional có default → optional nullable → `super.key`.
3. **Field khai báo sau constructor**, không trộn lẫn.
4. **Cho phép override style** (`backgroundColor`, `textColor`, `width`, `height`)
   nhưng **default phải lấy từ design system**.
5. **Đọc màu qua `AppColors.of(context)`** ở đầu `build`.
6. Dùng `super.key` (cú pháp mới), không dùng `Key? key}) : super(key: key)`.

### 3.3 Bộ component `aiWallet` đã có

Tham khảo khi cần cái tương tự:

```
common_view/buttons/app_button.dart        AppButton, AppOutlinedButton, AppTextButton
common_view/app_input_field.dart           AppInputField (label, hint, prefix/suffix, error)
common_view/app_card.dart                  AppCard
common_view/common_app_bar.dart            CommonAppBar
common_view/common_scaffold.dart           CommonScaffold (hideKeyboardWhenTouchOutside…)
common_view/category/category_grid.dart    CategoryGrid + CategoryItem
common_view/date_picker/app_date_picker.dart
common_view/numpad/app_numpad.dart
common_view/popup/common_dialog.dart       + popup_button, popup_type
common_view/shimmer/                       ShimmerLoading, CircleShimmer, RoundedRectangleShimmer
common_view/paged_view/                    CommonPagedListView / GridView / Sliver…
common_view/smooth_border/                 SmoothBorderRadius (bo góc mượt kiểu iOS)
```

### 3.4 Đăng ký vào barrel

Mọi widget dùng chung phải được export trong `app/lib/app.dart`:

```dart
export 'common_view/buttons/app_button.dart';
```

Nhờ đó mọi nơi chỉ cần `import '../../app.dart';`.

---

## 4. Font

### 4.1 Khai báo

Font đặt ở `app/assets/fonts/<TenFont>/`, khai báo trong `app/pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/images/
    - assets/fonts/Inter/
  fonts:
    - family: Inter
      fonts:
        - asset: assets/fonts/Inter/Inter-Black.otf
          weight: 900
        - asset: assets/fonts/Inter/Inter-Bold.otf
          weight: 700
        # ... đủ các weight 100–900, kèm bản Italic
```

### 4.2 Cách dùng

**Không** set `fontFamily` rải rác trong widget. Chỉ khai báo một lần trong
`AppTextStyles._baseTextStyle`, rồi mọi style `merge` từ đó:

```dart
static const _fontFamily = 'Inter';

static const _baseTextStyle = TextStyle(
  fontFamily: _fontFamily,
  letterSpacing: _defaultLetterSpacing,
  decoration: TextDecoration.none,
);
```

Đổi font cho dự án mới = sửa 1 chỗ này + thay file asset + cập nhật `pubspec.yaml`.

---

## 5. Cấu trúc feature & BLoC

Mẫu nhất quán ở cả hai nhánh (xem `.kiro/steering/structure.md` để biết chi tiết
từng layer):

```
app/lib/ui/<feature>/
├── <feature>_page.dart
└── bloc/
    ├── <feature>_bloc.dart
    ├── <feature>_event.dart
    └── <feature>_state.dart
```

Ví dụ thật từ `lucky_wheels`: `create_wheel/`, `edit_wheel/`, `details_wheel/`,
`history/`, `home/`, `main/`, `settings/`. Popup/sheet không có bloc riêng thì
đặt gọn trong `ui/popups/`.

Quy tắc:

- Page: `@RoutePage()`, `State extends BasePageState<Page, Bloc>`, override
  `buildPage` (và `buildPageListeners` nếu cần listen).
- Bloc: `@Injectable()`, `extends BaseBloc<Event, State>`, đăng ký handler với
  `transformer: log()`, bọc logic trong `runBlocCatching`.
- State: immutable, dùng `copyWith`.
- Lấy dependency qua `GetIt.instance.get<T>()`; `BasePageState` đã nối sẵn
  `navigator`, `appBloc`, `commonBloc`, `exceptionHandler`.

### Import: barrel vs relative

- Giữa các module: dùng barrel — `package:domain/domain.dart`,
  `package:shared/shared.dart`, `package:resources/resources.dart`.
- Trong cùng module: dùng relative — `import '../../app.dart';`

> **Cảnh báo thực tế:** `dart fix --apply` có thể xoá import mà nó cho là không
> dùng. Nếu cùng file đó ở nhánh khác lại cần import ấy, merge sẽ vỡ. Việc này đã
> xảy ra với `home_bloc.dart` (mất `package:domain/domain.dart`). Sau khi chạy
> `dart fix`, nên xem lại diff phần import.

---

## 6. Localization

- File nguồn: `resources/lib/src/l10n/intl_en.arb`, `intl_vi.arb`
- Sinh code: `make l10n` (chạy `intl_utils:generate`)
- Dùng: `S.current.<key>` (đã có `S.delegate` gắn trong `MaterialApp`)

Thêm key mới → sửa **cả** file `.arb` → `make l10n`. Nếu quên, app sẽ lỗi
`The getter 'xxx' isn't defined for the type 'S'` (đã gặp 39 lỗi kiểu này khi
merge).

---

## 7. Đặt tên

| Loại | Quy ước | Ví dụ |
|---|---|---|
| File | `snake_case.dart` | `wallet_detail_page.dart` |
| Class | `PascalCase` | `WalletDetailPage` |
| Use case | hậu tố `UseCase` | `ListWheelsUseCase` |
| Input/Output của use case | hậu tố `Input`/`Output` | `ListWheelsInput` |
| Bloc | hậu tố `Bloc` | `HomeBloc` |
| Event | quá khứ / hành động đã xảy ra | `HomePageInitiated`, `WheelItemPressed` |
| Data model (module data) | hậu tố `Data` | `AuthResponseData` |
| Mapper | hậu tố `DataMapper` | `WheelDataMapper` |
| Widget dùng chung | tiền tố `App` hoặc `Common` | `AppButton`, `CommonScaffold` |
| Widget private trong file | tiền tố `_` | `_DotsIndicator`, `_LoadingItem` |
| Hằng design system | `AppSpacing` / `AppRadius` / `AppIconSize` | `AppSpacing.lg` |

Quy ước tên event đáng chú ý ở `lucky_wheels`: mô tả **việc đã xảy ra**, không
phải câu lệnh — `CreateWheelButtonPressed`, `DeleteButtonPressed`,
`HomePageRefreshed`.

---

## 8. Checklist khi bắt đầu dự án mới từ `main`

```bash
# 1. Tách nhánh
git checkout main && git pull
git checkout -b projects/<ten_du_an>

# 2. Đổi định danh app (xem trước rồi mới ghi)
make bundle_preview id=vn.com.myapp.app name="My App"
make bundle         id=vn.com.myapp.app name="My App"

# 3. Icon + splash
#    sửa app/app_icon/app-icon.yaml và app/splash/splash.yaml rồi:
make update_app_icon
make update_splash

# 4. Dựng lại toàn bộ
make switch

# 5. Chạy thử
make run_dev
```

Sau đó tuỳ biến design system cho dự án:
`app_colors.dart` (bộ màu), `app_text_styles.dart` (font + typography),
`assets/fonts/` (file font), `resources/lib/src/l10n/*.arb` (chuỗi).
