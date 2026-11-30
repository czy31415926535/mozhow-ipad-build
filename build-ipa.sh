#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
if [[ "$(uname -s)" != Darwin ]]; then
  printf '%s\n' '需要带 Xcode 的 macOS 环境来编译 iPadOS 应用。' >&2
  exit 2
fi
if [[ $# -gt 1 ]]; then echo 'usage: bash build-ipa.sh [absolute-output-ipa]' >&2; exit 2; fi
output="${1:-$root/Mozhou-unsigned.ipa}"
case "$output" in /*.ipa) ;; *) echo '请提供绝对 .ipa 文件路径' >&2; exit 2;; esac
if [[ -e "$output" ]]; then echo '文件已经存在，未覆盖' >&2; exit 2; fi
scratch="$(mktemp -d "${TMPDIR:-/tmp}/mozhow-build.XXXXXX")"
# The workspace is a unique, newly created temporary directory for this build.
trap 'if [[ -n "$scratch" && -d "$scratch" && "$(basename "$scratch")" == mozhow-build.* ]]; then rm -rf -- "$scratch"; fi' EXIT
xcodebuild -project "$root/Mozhou.xcodeproj" -scheme Mozhou -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$scratch/DerivedData" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
app="$scratch/DerivedData/Build/Products/Release-iphoneos/Mozhou.app"
test -f "$app/Info.plist" && test -x "$app/Mozhou"
mkdir "$scratch/Payload"
ditto "$app" "$scratch/Payload/Mozhou.app"
ditto -c -k --sequesterRsrc --keepParent "$scratch/Payload" "$output"
unzip -t "$output"
printf '未签名 IPA：%s\n' "$output"
