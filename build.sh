#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
app_dir="$project_dir/build/VibePet.app"
contents_dir="$app_dir/Contents"
build_arch_dir="$project_dir/build/arch"

rm -rf "$app_dir" "$build_arch_dir"
mkdir -p "$contents_dir/MacOS" "$contents_dir/Resources"
mkdir -p "$build_arch_dir"

swiftc \
  -sdk "$(xcrun --sdk macosx --show-sdk-path)" \
  -target arm64-apple-macos12.0 \
  -framework AppKit \
  "$project_dir/Sources/VibePet/"*.swift \
  -o "$build_arch_dir/VibePet-arm64"

swiftc \
  -sdk "$(xcrun --sdk macosx --show-sdk-path)" \
  -target x86_64-apple-macos12.0 \
  -framework AppKit \
  "$project_dir/Sources/VibePet/"*.swift \
  -o "$build_arch_dir/VibePet-x86_64"

lipo -create \
  "$build_arch_dir/VibePet-arm64" \
  "$build_arch_dir/VibePet-x86_64" \
  -output "$contents_dir/MacOS/VibePet"

cp "$project_dir/Info.plist" "$contents_dir/Info.plist"
cp -R "$project_dir/Sources/VibePet/Resources/scratch" "$contents_dir/Resources/scratch"
cp -R "$project_dir/Sources/VibePet/Resources/walk" "$contents_dir/Resources/walk"
cp "$project_dir/Sources/VibePet/Resources/AppIcon.icns" "$contents_dir/Resources/AppIcon.icns"

codesign --force --sign - "$app_dir"
echo "$app_dir"
