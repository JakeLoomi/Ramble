#!/bin/bash
# Builds build/Ramble.app. Needs Xcode, and nothing else.
#   ./build.sh              for this Mac
#   ./build.sh --universal  for Apple silicon and Intel
set -euo pipefail
cd "$(dirname "$0")"

flags=(-c release)
if [ "${1:-}" = "--universal" ]; then flags+=(--arch arm64 --arch x86_64); fi
swift build "${flags[@]}"

app=build/Ramble.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build "${flags[@]}" --show-bin-path)/Ramble" "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
# Both apps share the version number in Ramble.cs.
version=$(sed -nE 's/^\[assembly: AssemblyVersion\("([0-9]+\.[0-9]+\.[0-9]+)\.0"\)\].*/\1/p' ../Ramble.cs)
if [ -z "$version" ]; then echo "No AssemblyVersion like 1.2.3.0 in Ramble.cs" >&2; exit 1; fi
for key in CFBundleShortVersionString CFBundleVersion; do plutil -replace "$key" -string "$version" "$app/Contents/Info.plist"; done
cp Resources/* ../LICENSE "$app/Contents/Resources/"
mkdir "$app/Contents/Resources/shared"
cp ../shared/{app,prompts,rules,languages,languages-mac}.json "$app/Contents/Resources/shared/"

# A real certificate lets macOS see that a rebuild is the same app, so permissions should last.
# It carries your name, so set SIGN_AS=- before sharing a build if you would rather it didn't.
SIGN_AS=${SIGN_AS:-$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)".*/\1/p' | head -1)}
codesign --force --options runtime --entitlements Ramble.entitlements --sign "${SIGN_AS:--}" "$app"
echo "Built mac/$app $version"
