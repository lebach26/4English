# melos được cài LOCAL trong pubspec.yaml ở gốc (từ melos 3.0.0 trở đi bắt buộc
# như vậy). Dùng `dart run melos` thay vì melos global — bản global đã hỏng sau
# khi nâng Dart 3.6.2 và làm mọi lệnh melos FAIL IM LẶNG.
#
# CI=true để bỏ qua prompt "có muốn update melos?" — prompt này crash khi
# không có TTY (StdinException: Error getting terminal echo mode).
MELOS := CI=true dart run melos

update_app_icon:
	cd app && dart run flutter_launcher_icons:main -f app_icon/app-icon.yaml

update_splash:
	cd app && dart run flutter_native_splash:create --path=splash/splash.yaml

remove_splash:
	cd app && dart run flutter_native_splash:remove --path=splash/splash.yaml

l10n:
	@$(MELOS) run l10n

test:
	@$(MELOS) run test

test_app:
	@$(MELOS) run test_app

test_domain:
	@$(MELOS) run test_domain

test_data:
	@$(MELOS) run test_data

test_shared:
	@$(MELOS) run test_shared

clean:
	@$(MELOS) clean

pub_get:
	@$(MELOS) bootstrap

format:
	@$(MELOS) run format

analyze:
	@$(MELOS) run analyze

analyze_app:
	@$(MELOS) run analyze_app

analyze_data:
	@$(MELOS) run analyze_data

analyze_domain:
	@$(MELOS) run analyze_domain

analyze_shared:
	@$(MELOS) run analyze_shared

lint:
	@$(MELOS) run lint

# Các target metrics* đã bị gỡ cùng dart_code_metrics (xem DEPENDENCIES.md mục 1).

format_lint:
	@$(MELOS) run format_lint

test_coverage:
	@$(MELOS) run test_coverage

check_unused_files:
	@$(MELOS) run check_unused_files

sync:
	@$(MELOS) bootstrap
	@$(MELOS) run l10n
	@$(MELOS) run force_build_all

build_all:
	@$(MELOS) run build_all
build_app:
	@$(MELOS) run build_app
build_domain:
	@$(MELOS) run build_domain
build_data:
	@$(MELOS) run build_data
build_shared:
	@$(MELOS) run build_shared
force_build_all:
	@$(MELOS) run force_build_all
force_build_app:
	@$(MELOS) run force_build_app
force_build_domain:
	@$(MELOS) run force_build_domain
force_build_data:
	@$(MELOS) run force_build_data
force_build_shared:
	@$(MELOS) run force_build_shared
watch_all:
	@$(MELOS) run watch_all
watch_app:
	@$(MELOS) run watch_app
watch_domain:
	@$(MELOS) run watch_domain
watch_data:
	@$(MELOS) run watch_data
watch_shared:
	@$(MELOS) run watch_shared
force_watch_all:
	@$(MELOS) run force_watch_all
force_watch_app:
	@$(MELOS) run force_watch_app
force_watch_domain:
	@$(MELOS) run force_watch_domain
force_watch_data:
	@$(MELOS) run force_watch_data
force_watch_shared:
	@$(MELOS) run force_watch_shared

run_dev:
	cd tools && ./build_and_run_app.sh develop run

run_prod:
	cd tools && ./build_and_run_app.sh production run

build_dev_apk:
	cd tools && ./build_and_run_app.sh develop build apk

build_prod_apk:
	cd tools && ./build_and_run_app.sh production build apk

build_dev_bundle:
	cd tools && ./build_and_run_app.sh develop build appbundle

build_prod_bundle:
	cd tools && ./build_and_run_app.sh production build appbundle

build_dev_ios:
	cd tools && ./build_and_run_app.sh develop build ios

build_prod_ios:
	cd tools && ./build_and_run_app.sh production build ios

build_dev_ipa:
	cd tools && ./build_and_run_app.sh develop build ipa --export-options-plist=ios/exportOptions.plist

build_prod_ipa:
	cd tools && ./build_and_run_app.sh production build ipa --export-options-plist=ios/exportOptions.plist

pub_get_data:
	@$(MELOS) run pub_get_data
pub_get_domain:
	@$(MELOS) run pub_get_domain
pub_get_app:
	@$(MELOS) run pub_get_app
pub_get_shared:
	@$(MELOS) run pub_get_shared

pub_get_resources:
	@$(MELOS) run pub_get_resources

check_commit_message:
	./tools/check_commit_message.sh

gen_env:
	dart run tools/gen_env.dart

pub_upgrade:
	$(MELOS) pub_upgrade

create:
	python3 tools/generate_file.py $(name)
	@$(MELOS) run force_build_domain
	@$(MELOS) run force_build_app

# Liet ke file generated mo coi (khong xoa). Chay sau khi doi branch.
check_orphans:
	python3 tools/clean_orphans.py

# Xoa file generated mo coi + cache build_runner, roi sinh lai toan bo.
# Day la lenh NEN CHAY MOI KHI DOI BRANCH/PROJECT.
switch:
	python3 tools/clean_orphans.py --apply --with-cache
	@$(MELOS) bootstrap
	@$(MELOS) run l10n
	@$(MELOS) run force_build_all_seq

# Doi bundle identity sang du an moi (xem truoc, khong ghi file).
#   make bundle_preview id=vn.com.myapp.app name="My App"
bundle_preview:
	python3 tools/new_bundle.py --id $(id) --name "$(name)"

# Doi bundle identity sang du an moi (ghi file that).
#   make bundle id=vn.com.myapp.app name="My App"
bundle:
	python3 tools/new_bundle.py --id $(id) --name "$(name)" --apply

