# Project Structure

## Monorepo Modules

The repo is a Melos workspace. Each top-level folder is an independent Dart/Flutter package with its own `pubspec.yaml`. Dependencies flow in one direction following Clean Architecture (inner layers know nothing about outer layers).

```
mobile/
├── domain/      # Business layer: entities, use cases, repository INTERFACES, navigation contracts
├── data/        # Data layer: repository IMPLEMENTATIONS, models, mappers, data sources (api/db/preference)
├── resources/   # Generated localization (l10n) and shared resource definitions
├── shared/      # Cross-cutting utilities: BaseBloc, DisposeBag, LogMixin, common widgets/helpers
├── app/         # Presentation layer: Flutter UI, BLoCs, pages, navigation, DI wiring, app entry
├── tools/       # Scripts: build_and_run_app.sh, generate_file.py, gen_env.dart, etc.
├── document/    # Architecture docs/diagrams
├── makefile     # Command entry points (wrap Melos scripts)
└── melos.yaml   # Workspace + script definitions
```

**Dependency direction:** `app` → `domain` + `data` + `shared` + `resources`; `data` → `domain`; `domain` depends on nothing app-specific. Keep domain pure (no Flutter UI imports).

## Layer Responsibilities

- **domain/lib/src/**
  - `entity/` — domain models (incl. `base/`, `enum/`)
  - `usecase/` — one use case per file; base classes in `usecase/base/{future,stream,io,sync}/`
  - `repository/` — abstract repository interfaces
  - `navigation/` — `AppNavigator`, route info, popup info contracts
- **data/lib/src/repository/**
  - `repository_impl.dart` — implements domain repositories
  - `model/` — data models (freezed, with `base_data/`)
  - `mapper/` — map data models ↔ domain entities
  - `source/` — `api/`, `database/`, `preference/`, `location/`
  - `converter/` — JSON converters
- **app/lib/**
  - `app/` — `my_app.dart`, root `AppBloc`
  - `base/` — `BasePageState`, base bloc glue
  - `ui/<feature>/` — feature pages + `bloc/`
  - `common_view/`, `shared_view/` — reusable widgets
  - `navigation/` — `auto_route` impl, routes, middleware, observers, mappers
  - `di/` — `get_it`/`injectable` setup
  - `config/`, `exception_handler/`, `helper/`, `utils/`, `resource/`

## Feature Pattern (per UI feature)

Each feature under `app/lib/ui/<feature>/` follows:

```
<feature>/
├── <feature>_page.dart        # StatefulWidget; State extends BasePageState<Page, Bloc>
└── bloc/
    ├── <feature>_bloc.dart    # @Injectable, extends BaseBloc<Event, State>
    ├── <feature>_event.dart
    └── <feature>_state.dart   # immutable, uses copyWith
```

Conventions:

- Pages are annotated with `@RoutePage()` and override `buildPage` (and optionally `buildPageListeners`).
- Bloc handlers use `runBlocCatching` for error handling and `transformer: log()` on `on<Event>` registrations.
- Access dependencies via `GetIt.instance.get<T>()`; blocs are obtained through `BasePageState` which wires `navigator`, `appBloc`, `commonBloc`, `exceptionHandler`.
- Use `make create name="feature_name"` to scaffold new features rather than creating files by hand.

## Naming

- Files: `snake_case.dart`. Classes: `PascalCase`. Use cases end in `UseCase`, blocs in `Bloc`, data models in `Data`, mappers in `DataMapper`.
- Library packages are imported via their barrel files: `package:domain/domain.dart`, `package:shared/shared.dart`, etc. Use relative imports within a module.
