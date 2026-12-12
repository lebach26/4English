# Tech Stack & Commands

## Core

- **Language:** Dart (SDK >=2.17, project targets Dart 2.18.5)
- **Framework:** Flutter (SDK 3.7.1)
- **Architecture:** Clean Architecture + BLoC pattern
- **Monorepo tooling:** [Melos](https://pub.dev/packages/melos) (2.8.0) with pubspec overrides

## Key Libraries

- **State management:** `flutter_bloc`, `rxdart`
- **DI:** `get_it` + `injectable` (codegen)
- **Routing:** `auto_route` (codegen, `@RoutePage()`)
- **Codegen / data classes:** `freezed`, `build_runner`, `flutter_gen`, `injectable_generator`, `auto_route_generator`
- **Networking:** `dio` (in data module)
- **Local DB:** `objectbox`; **Preferences:** `encrypted_shared_preferences`
- **UI:** `flutter_screenutil` (responsive), `flutter_svg`, `cached_network_image`, `infinite_scroll_pagination`, `shimmer`, `loading_indicator`
- **Localization:** `flutter_localizations` + `intl_utils` (generated in `resources` module)
- **Testing:** `flutter_test`, `bloc_test`, `mocktail`
- **Lint/metrics:** `flutter_lints`, `dart_code_metrics`

## Commands

Use the `makefile` targets at the repo root (they wrap Melos scripts). Run from the repo root.

### Setup

```
make gen_env          # generate environment config
make sync             # bootstrap + l10n + force build_runner (full setup)
make pub_get          # melos bootstrap (install deps across modules)
```

### Code generation (build_runner)

```
make build_all              # build_runner build, all modules
make force_build_all        # build with --delete-conflicting-outputs
make watch_all              # build_runner watch
make l10n                   # generate localizations
```

Per-module variants exist: `build_app`, `build_domain`, `build_data`, `build_shared` (and `force_*` / `watch_*`).

### Run & build

```
make run_dev          # run develop flavor
make run_prod         # run production flavor
make build_dev_apk / build_prod_apk
make build_dev_bundle / build_prod_bundle
make build_dev_ios / build_prod_ios
make build_dev_ipa / build_prod_ipa
```

### Quality

```
make format           # format (excludes generated *.g/*.freezed/*.gr/*.config/*.mocks)
make analyze          # flutter analyze all modules
make metrics          # dart_code_metrics
make lint             # analyze + metrics
make format_lint      # format + lint
make test             # run all module tests
make test_coverage    # tests + lcov coverage report
```

Per-module: `test_app`, `test_domain`, `test_data`, `test_shared`, `analyze_app`, etc.

### Scaffolding

```
make create name="feature_name"   # generate a new feature, then rebuild domain + app
```

## Conventions

- **Always run code generation** after changing anything annotated with `@Injectable`, `@RoutePage`, `freezed`, or l10n. Prefer `force_build_*` when outputs conflict.
- **Never hand-edit generated files:** `*.g.dart`, `*.freezed.dart`, `*.gr.dart`, `*.config.dart`, `*.mocks.dart`, and anything under `generated/`.
- Line length is **100** for formatting (160 for flutter_gen output).
- Use `Dimens.dX.responsive()`, `AppColors.current`, and `AppTextStyles.*` instead of hard-coded values.
