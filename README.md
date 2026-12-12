# Project Architecture

Flutter project using clean architecture and bloc pattern.

![Architecture](document/architecture.jpg?raw=true)

## Features

1. Architecture: Clean Architecture
1. REST API: [dio](https://pub.dev/packages/dio)
1. Database: [objectbox](https://pub.dev/packages/objectbox)
1. Shared Preferences: [encrypted_shared_preferences](https://pub.dev/packages/encrypted_shared_preferences)
1. Data class: [freezed](https://pub.dev/packages/freezed)
1. Lint: [flutter_lints](https://pub.dev/packages/flutter_lints)

## Getting Started

### Requirements

- Dart: 2.18.5
- Flutter SDK: 3.7.1
- Melos: 2.8.0
- CocoaPods: 1.11.2

### Install

- WARN: If you already installed `melos`, you could omit this step.

- Install melos:

  - Run `dart pub global activate melos 2.8.0`

- Export paths:
  - Add to `.zshrc` or `.bashrc` file

```
export PATH="$PATH:<path to flutter>/flutter/bin"
export PATH="$PATH:<path to flutter>/flutter/bin/cache/dart-sdk/bin"
export PATH="$PATH:~/.pub-cache/bin"
```

    - Save file `.zshrc`
    - Run `source ~/.zshrc`

### Config and run app

- cd to root folder of project
- Run `make gen_env`
- Run `make sync`
- Run `make run_dev`

### Create a feature

- Run `make create name="feature_name"`
