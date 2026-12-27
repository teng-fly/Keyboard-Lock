#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p .build/ModuleCache dist
product='dist/键盘清洁锁.app'
flags=(-module-cache-path .build/ModuleCache -swift-version 6 -parse-as-library -warnings-as-errors)
native="$(uname -m)-apple-macosx13.0"
if [[ "${1:-}" == test ]]; then
    xcrun swiftc "${flags[@]}" -target "$native" -D TESTING Sources/*.swift Tests/*.swift -o .build/KeyWipeTests
    .build/KeyWipeTests "${2:-}"
    exit
fi
plutil -lint Assets/Info.plist
if [[ "${1:-}" == release ]]; then
    work=$(mktemp -d .build/release.XXXXXXXX)
    product="$work/键盘清洁锁.app"
fi
mkdir -p "$product/Contents/MacOS" "$product/Contents/Resources"
cp Assets/Info.plist "$product/Contents/"
cp Assets/AppIcon.icns "$product/Contents/Resources/"
flags+=(-O -whole-module-optimization -module-name KeyWipe)
binary="$product/Contents/MacOS/KeyWipe"
if [[ "${1:-}" == release ]]; then
    for cpu in arm64 x86_64; do
        xcrun swiftc "${flags[@]}" -target "$cpu-apple-macosx13.0" Sources/*.swift -o "$work/KeyWipe.$cpu"
    done
    xcrun lipo -create "$work/KeyWipe.arm64" "$work/KeyWipe.x86_64" -output "$binary"
    for cpu in arm64 x86_64; do
        xcrun lipo "$binary" -verify_arch "$cpu"
    done
else
    xcrun swiftc "${flags[@]}" -target "$native" Sources/*.swift -o "$binary"
fi
codesign --force --sign - --options runtime --timestamp=none "$product"
codesign --verify --all-architectures --strict --verbose=2 "$product"
if [[ "${1:-}" == release ]]; then
    python3 Tools/PackageRelease.py "$product"
fi
echo "已构建 $PWD/$product"
