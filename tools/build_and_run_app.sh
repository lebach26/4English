#!/bin/zsh
parent_path=$( cd "$(dirname "${(%):-%N}")" ; pwd -P ) # nals_flutter_project_template/tools
root_project_path=$(dirname $parent_path)
env_path="$root_project_path/env/$1.env"

dart_define=()
while read line || [ -n "$line" ]; do
    if [[ $line =~ ^[A-Za-z_]+=.*$ ]]; then
        dart_define+=(--dart-define "$line")
    fi
done < $env_path

cd ../app
# $1: flavor (develop/qa/staging/production)
# $2: build/run
# $3 (optional): apk/appbundle/ios/ipa
# $4 (optional): --export-options-plist=ios/exportOptions.plist

# Cổng cho Dart Development Service (DDS).
# Flutter 3.27 vẫn nhận --observatory-port nhưng đã ẩn khỏi help;
# --dds-port là tên hiện hành.
DDS_PORT=8181

# Các flag dưới đây CHỈ hợp lệ với `flutter run`, không dùng được cho
# `flutter build` (đã kiểm chứng: build apk báo
# "Could not find an option named hot" / "named no-enable-impeller"):
#   --hot, --dds-port, --no-enable-impeller
#
# Với lệnh build, việc tắt Impeller trên Android phải khai báo qua
# meta-data trong AndroidManifest.xml, không phải bằng flag.
cmd=(flutter "$2")
[[ -n "$3" ]] && cmd+=("$3")
[[ -n "$4" ]] && cmd+=("$4")
cmd+=(-t lib/main.dart --flavor "$1" "${dart_define[@]}")

if [[ "$2" == "run" ]]; then
    cmd+=(--no-enable-impeller --dds-port="$DDS_PORT" --hot)
fi

echo "${cmd[@]}"
"${cmd[@]}"
