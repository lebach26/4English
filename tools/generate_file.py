#!/usr/bin/env python3
"""Sinh khung một feature mới: page + bloc/event/state + use case.

CÁCH DÙNG
---------
    make create name="wallet_detail"

    # hoặc gọi trực tiếp
    python3 tools/generate_file.py wallet_detail
    python3 tools/generate_file.py wallet_detail --force       # ghi đè nếu đã có
    python3 tools/generate_file.py welcome --no-usecase        # màn tĩnh, không cần use case

TẠO RA GÌ
---------
    app/lib/ui/<name>/<name>_page.dart
    app/lib/ui/<name>/bloc/<name>_bloc.dart
    app/lib/ui/<name>/bloc/<name>_event.dart
    app/lib/ui/<name>/bloc/<name>_state.dart
    domain/lib/src/usecase/<name>_use_case.dart   (bỏ qua nếu --no-usecase)

và thêm dòng export use case vào domain/lib/domain.dart (bỏ qua nếu --no-usecase).

Với --no-usecase: bloc sinh ra có constructor rỗng (không nhận use case),
phù hợp màn tĩnh hoặc màn chỉ dùng state/navigation.

Sau đó `make create` chạy force_build_domain + force_build_app để sinh
.freezed.dart / .config.dart / .gr.dart.

QUY ƯỚC ÁP DỤNG (xem CONVENTIONS.md)
------------------------------------
* Cú pháp Dart mới: `super.key`, không dùng `Key? key}) : super(key: key)`.
* State/Event/Input/Output dùng `@freezed` + `part` + factory constructor —
  khớp với pattern thật trong repo (ví dụ home_state.dart,
  get_initial_app_data_use_case.dart).
* Bloc đăng ký handler với `transformer: log()` và bọc logic trong
  `runBlocCatching`.
* Chỉ import những gì template thực sự dùng, tránh cảnh báo `unused_import`.
* Page dùng khuôn bố cục của Hệ thống thiết kế Gaplai (`PushScaffold`,
  `TabScaffold`, `ReaderScaffold`, `ReviewScaffold`) cùng token `AppType`,
  `AppSpace`, `AppSize` và `context.colors` — không gõ mã màu hay số đo.
* Chữ lấy từ `S.current.<ma>` (sinh từ `app_vi.arb`), không chữ cứng.
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

SCREEN_DIR = os.path.join(ROOT, "app", "lib", "ui")
USE_CASE_DIR = os.path.join(ROOT, "domain", "lib", "src", "usecase")
DOMAIN_BARREL = os.path.join(ROOT, "domain", "lib", "domain.dart")

SNAKE_CASE_RE = re.compile(r"^[a-z][a-z0-9]*(_[a-z0-9]+)*$")


# ─────────────────────────────────────────────────────────────────────────────
# Templates
# ─────────────────────────────────────────────────────────────────────────────

PAGE_TEMPLATE = """import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import '../../app.dart';
import 'bloc/{file_name}_bloc.dart';
import 'bloc/{file_name}_event.dart';

@RoutePage()
class {class_name}Page extends StatefulWidget {{
  const {class_name}Page({{super.key}});

  @override
  State<{class_name}Page> createState() => _{class_name}PageState();
}}

class _{class_name}PageState
    extends BasePageState<{class_name}Page, {class_name}Bloc> {{
  @override
  void initState() {{
    super.initState();
    bloc.add(const {class_name}PageInitiated());
  }}

  @override
  Widget buildPage(BuildContext context) {{
    // Khuôn B của Hệ thống thiết kế Gaplai (màn đẩy vào). Đổi sang
    // TabScaffold / ReaderScaffold / ReviewScaffold nếu màn thuộc khuôn khác.
    return PushScaffold(
      leading: AppIconButton(
        icon: AppIcons.back,
        onTap: () => navigator.pop(),
        semanticsLabel: S.current.a11yBack,
      ),
      child: SingleChildScrollView(
        child: AppGutter(
          vertical: AppSpace.s4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TODO: thay bang chu lay tu app_vi.arb qua S.current.
              Text(
                '{class_name}',
                style: AppType.display.copyWith(color: context.colors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }}
}}
"""

EVENT_TEMPLATE = """import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part '{file_name}_event.freezed.dart';

abstract class {class_name}Event extends BaseBlocEvent {{
  const {class_name}Event();
}}

@freezed
class {class_name}PageInitiated extends {class_name}Event
    with _${class_name}PageInitiated {{
  const factory {class_name}PageInitiated() = _{class_name}PageInitiated;
}}
"""

STATE_TEMPLATE = """import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_state.dart';

part '{file_name}_state.freezed.dart';

@freezed
class {class_name}State extends BaseBlocState with _${class_name}State {{
  factory {class_name}State({{
    @Default(false) bool isLoading,
  }}) = _{class_name}State;
}}
"""

# Bloc có kèm use case (mặc định).
BLOC_TEMPLATE = """import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import '{file_name}_event.dart';
import '{file_name}_state.dart';

@Injectable()
class {class_name}Bloc extends BaseBloc<{class_name}Event, {class_name}State> {{
  {class_name}Bloc(this._{camel_name}UseCase) : super({class_name}State()) {{
    on<{class_name}PageInitiated>(
      _on{class_name}PageInitiated,
      transformer: log(),
    );
  }}

  final {class_name}UseCase _{camel_name}UseCase;

  FutureOr<void> _on{class_name}PageInitiated(
    {class_name}PageInitiated event,
    Emitter<{class_name}State> emit,
  ) async {{
    await runBlocCatching(
      action: () async {{
        // TODO: goi use case, vi du
        // final output = await _{camel_name}UseCase
        //     .execute(const {class_name}Input());
        // emit(state.copyWith(...));
      }},
      doOnSubscribe: () async => emit(state.copyWith(isLoading: true)),
      doOnSuccessOrError: () async => emit(state.copyWith(isLoading: false)),
    );
  }}
}}
"""

# Bloc KHÔNG kèm use case (dùng với --no-usecase).
# Cho màn hình tĩnh hoặc màn chỉ dùng state/navigation, chưa gọi business logic.
BLOC_TEMPLATE_NO_USECASE = """import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../app.dart';
import '{file_name}_event.dart';
import '{file_name}_state.dart';

@Injectable()
class {class_name}Bloc extends BaseBloc<{class_name}Event, {class_name}State> {{
  {class_name}Bloc() : super({class_name}State()) {{
    on<{class_name}PageInitiated>(
      _on{class_name}PageInitiated,
      transformer: log(),
    );
  }}

  FutureOr<void> _on{class_name}PageInitiated(
    {class_name}PageInitiated event,
    Emitter<{class_name}State> emit,
  ) async {{
    // TODO: xu ly khoi tao man hinh neu can.
  }}
}}
"""

USE_CASE_TEMPLATE = """import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part '{file_name}_use_case.freezed.dart';

@Injectable()
class {class_name}UseCase
    extends BaseFutureUseCase<{class_name}Input, {class_name}Output> {{
  const {class_name}UseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<{class_name}Output> buildUseCase({class_name}Input input) async {{
    // TODO: goi repository va tra ve Output
    return const {class_name}Output();
  }}
}}

@freezed
class {class_name}Input extends BaseInput with _${class_name}Input {{
  const factory {class_name}Input() = _{class_name}Input;
}}

@freezed
class {class_name}Output extends BaseOutput with _${class_name}Output {{
  const factory {class_name}Output() = _{class_name}Output;
}}
"""

EXPORT_LINE = "export 'src/usecase/{file_name}_use_case.dart';\n"


# ─────────────────────────────────────────────────────────────────────────────
# Helpers
# ─────────────────────────────────────────────────────────────────────────────


def to_pascal_case(snake: str) -> str:
    return "".join(part[:1].upper() + part[1:] for part in snake.split("_"))


def to_camel_case(snake: str) -> str:
    pascal = to_pascal_case(snake)
    return pascal[:1].lower() + pascal[1:]


def validate_name(value: str) -> str:
    if not SNAKE_CASE_RE.match(value):
        raise argparse.ArgumentTypeError(
            f"'{value}' phai la snake_case (chu thuong, phan cach bang _). "
            "Vi du: wallet_detail"
        )
    return value


def rel(path: str) -> str:
    return os.path.relpath(path, ROOT)


def write_file(path: str, content: str, force: bool) -> bool:
    """Ghi file. Trả về False nếu bỏ qua vì đã tồn tại."""
    if os.path.exists(path) and not force:
        print(f"  BO QUA (da ton tai): {rel(path)}")
        return False

    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(content)
    print(f"  tao: {rel(path)}")
    return True


def add_export(file_name: str) -> None:
    """Thêm dòng export vào domain barrel, bỏ qua nếu đã có."""
    line = EXPORT_LINE.format(file_name=file_name)

    if not os.path.isfile(DOMAIN_BARREL):
        print(f"  CANH BAO: khong thay {rel(DOMAIN_BARREL)}", file=sys.stderr)
        return

    with open(DOMAIN_BARREL, encoding="utf-8") as handle:
        content = handle.read()

    if line.strip() in content:
        print(f"  BO QUA (export da co): {rel(DOMAIN_BARREL)}")
        return

    # Đảm bảo file kết thúc bằng newline trước khi nối thêm
    if content and not content.endswith("\n"):
        content += "\n"

    with open(DOMAIN_BARREL, "w", encoding="utf-8") as handle:
        handle.write(content + line)

    print(f"  them export: {rel(DOMAIN_BARREL)}")


def format_files(paths: list[str]) -> None:
    """Chạy dart format để code sinh ra đúng style ngay."""
    if not paths:
        return
    try:
        subprocess.run(
            ["dart", "format", "--line-length", "100", *paths],
            check=False,
            capture_output=True,
        )
        print("  da chay dart format")
    except FileNotFoundError:
        print("  BO QUA dart format (khong tim thay lenh dart)", file=sys.stderr)


# ─────────────────────────────────────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────────────────────────────────────


def generate(file_name: str, force: bool, with_use_case: bool) -> list[str]:
    class_name = to_pascal_case(file_name)
    camel_name = to_camel_case(file_name)

    fmt = {
        "file_name": file_name,
        "class_name": class_name,
        "camel_name": camel_name,
    }

    feature_dir = os.path.join(SCREEN_DIR, file_name)
    bloc_dir = os.path.join(feature_dir, "bloc")

    # Bloc có constructor nhận use case hay không, tuỳ cờ.
    bloc_template = BLOC_TEMPLATE if with_use_case else BLOC_TEMPLATE_NO_USECASE

    targets = [
        (os.path.join(feature_dir, f"{file_name}_page.dart"), PAGE_TEMPLATE),
        (os.path.join(bloc_dir, f"{file_name}_bloc.dart"), bloc_template),
        (os.path.join(bloc_dir, f"{file_name}_event.dart"), EVENT_TEMPLATE),
        (os.path.join(bloc_dir, f"{file_name}_state.dart"), STATE_TEMPLATE),
    ]

    # Chỉ sinh use case + export khi được yêu cầu.
    if with_use_case:
        targets.append((
            os.path.join(USE_CASE_DIR, f"{file_name}_use_case.dart"),
            USE_CASE_TEMPLATE,
        ))

    written: list[str] = []
    for path, template in targets:
        if write_file(path, template.format(**fmt), force):
            written.append(path)

    if with_use_case:
        add_export(file_name)

    return written


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Sinh khung feature moi (page + bloc + use case).",
    )
    parser.add_argument(
        "name",
        type=validate_name,
        help="Ten feature dang snake_case, vi du wallet_detail",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Ghi de file da ton tai (mac dinh bo qua de khong mat code).",
    )
    parser.add_argument(
        "--no-usecase",
        action="store_true",
        help="Khong sinh use case (va khong them export). Dung cho man tinh "
        "hoac man chi dung state/navigation, chua goi business logic.",
    )
    args = parser.parse_args()

    with_use_case = not args.no_usecase

    class_name = to_pascal_case(args.name)
    suffix = "" if with_use_case else " (khong use case)"
    print(f"Sinh feature '{args.name}' (class: {class_name}...){suffix}\n")

    written = generate(args.name, args.force, with_use_case)
    format_files(written)

    if not written:
        print("\nKhong co file nao duoc tao. Dung --force neu muon ghi de.")
        return 0

    print(f"\nDa tao {len(written)} file.")
    print("\nBuoc tiep theo:")
    print("  1. Them route vao app/lib/navigation/routes/app_router.dart")
    print("  2. Chay code generation:")
    if with_use_case:
        print("     make force_build_domain && make force_build_app")
    else:
        # Khong dong vao domain nen chi can build app.
        print("     make force_build_app")
    print("     (make create da tu chay force_build_domain + force_build_app)")

    return 0


if __name__ == "__main__":
    sys.exit(main())
