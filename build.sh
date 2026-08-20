#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
app_dir="$project_dir/build/VibePet.app"
contents_dir="$app_dir/Contents"

mkdir -p "$contents_dir/MacOS" "$contents_dir/Resources"

swiftc \
  -sdk "$(xcrun --sdk macosx --show-sdk-path)" \
  -framework AppKit \
  "$project_dir/Sources/VibePet/main.swift" \
  -o "$contents_dir/MacOS/VibePet"

cp "$project_dir/Info.plist" "$contents_dir/Info.plist"
cp "$project_dir/Sources/VibePet/Resources/capvolt.png" "$contents_dir/Resources/capvolt.png"

codesign --force --sign - "$app_dir"
echo "$app_dir"
