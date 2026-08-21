#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
dist_dir="$project_dir/dist"
app_dir="$dist_dir/桌宠.app"
zip_path="$dist_dir/桌宠-macOS.zip"
package_dir="$dist_dir/桌宠-macOS"

"$project_dir/build.sh"

rm -rf "$app_dir" "$zip_path" "$package_dir"
mkdir -p "$dist_dir"
ditto "$project_dir/build/VibePet.app" "$app_dir"
codesign --force --deep --sign - "$app_dir"
mkdir -p "$package_dir"
ditto "$app_dir" "$package_dir/桌宠.app"
cp "$project_dir/安装说明.txt" "$package_dir/安装说明.txt"
ditto -c -k --sequesterRsrc --keepParent "$package_dir" "$zip_path"
rm -rf "$package_dir"

echo "$app_dir"
echo "$zip_path"
