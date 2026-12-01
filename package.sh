#!/bin/bash
#
# Make the release archives in dist/ from what build_toolchain.sh and build_libs.sh built:
#
#   bmad-wasm-toolchain-<os>-<arch>.tar.zst   The compiler (runs on <os>-<arch>), its modules and runtime.
#   bmad-wasm-toolchain-libs.tar.zst          The libraries. WebAssembly only: the same for every host.
#
# Both unpack into bmad-wasm-toolchain/, which is then the toolchain directory.

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/env.sh"

version=${1:-$(git -C "$HERE" describe --tags --always --dirty)}
host="$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m)"
dist="$HERE/dist"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
root="$stage/bmad-wasm-toolchain"

mkdir -p "$dist" "$root/build/bin" "$root/build/include" "$root/wasm" "$root/share"
cp -a "$TC"/build/bin/flang* "$TC/build/bin/emflang" "$root/build/bin/"
cp -a "$TC/build/include/flang" "$root/build/include/"
cp -a "$TC/wasm/lib" "$root/wasm/"
cp -a "$TC/share/cmake" "$root/share/"
{
  echo "version=$version"
  echo "host=$host"
  echo "flang=$("$FLANG" --version | head -1)"
  echo "llvm_commit=$LLVM_COMMIT"
  echo "libs_commit=$LIBS_COMMIT"
  echo "emscripten=$EMSCRIPTEN_VERSION"
} > "$root/share/VERSION"
cat "$root/share/VERSION"
tar -C "$stage" -cf - bmad-wasm-toolchain | zstd -q -T0 -19 -f -o "$dist/bmad-wasm-toolchain-$host.tar.zst"

rm -rf "$root"
mkdir -p "$root"
cp -a "$PREFIX" "$root/prefix"
# Libtool and pkg-config files hold the paths of the machine that built them.
find "$root/prefix" \( -name '*.la' -o -name '*.pc' \) -delete
tar -C "$stage" -cf - bmad-wasm-toolchain | zstd -q -T0 -19 -f -o "$dist/bmad-wasm-toolchain-libs.tar.zst"

ls -lh "$dist"
