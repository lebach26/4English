# Product

A Flutter mobile application (iOS & Android) built as a reusable base/starter project following Clean Architecture and the BLoC pattern. It ships with foundational capabilities that most apps need out of the box:

- Authentication and user/session management (token refresh, force logout)
- Localization (l10n) and light/dark theming
- REST API integration, local persistence, and encrypted preferences
- Paginated lists with pull-to-refresh and shimmer loading
- Centralized navigation, popups, and exception handling

The codebase is structured as a multi-module monorepo so business logic, data access, UI, and shared utilities stay decoupled and independently testable. New features are scaffolded with a generator to keep structure consistent.

Build flavors: `develop` and `production`.
