#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
app_dir="$project_dir/build/VibePet.app"
contents_dir="$app_dir/Contents"

mkdir -p "$contents_dir/MacOS" "$contents_dir/Resources"
rm -rf "$contents_dir/Resources/scratch" "$contents_dir/Resources/walk"

swiftc \
  -sdk "$(xcrun --sdk macosx --show-sdk-path)" \
  -framework AppKit \
  "$project_dir/Sources/VibePet/main.swift" \
  -o "$contents_dir/MacOS/VibePet"

cp "$project_dir/Info.plist" "$contents_dir/Info.plist"
cp -R "$project_dir/Sources/VibePet/Resources/scratch" "$contents_dir/Resources/scratch"
cp -R "$project_dir/Sources/VibePet/Resources/walk" "$contents_dir/Resources/walk"

codesign --force --sign - "$app_dir"
echo "$app_dir"
