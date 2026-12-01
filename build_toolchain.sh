#!/bin/bash
#
# Build a Fortran compiler that targets WebAssembly, and its runtime library.
#
# Builds flang from the patched LLVM sources (natively: 25 minutes on a 12 core laptop, hours on
# a 4 core CI runner, 15 GB of disk) and then compiles the Fortran runtime library to WebAssembly
# with Emscripten. Run again after a change of the patches: only what changed is rebuilt.
#
# Needs: a C++ compiler, cmake, ninja and Emscripten (emcc) on the PATH.
# LLVM_CMAKE_ARGS: extra cmake options for the LLVM build (EG to limit the memory used by linking).

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/env.sh"

mkdir -p "$TC" && cd "$TC"

# A shallow clone of exactly the pinned commit.
if [ "$(git -C llvm-project rev-parse HEAD 2>/dev/null)" != "$LLVM_COMMIT" ]; then
  rm -rf llvm-project
  git init -q llvm-project
  git -C llvm-project fetch -q --depth=1 "$LLVM_REPO" "$LLVM_COMMIT"
  git -C llvm-project checkout -q FETCH_HEAD
fi

# Patches on top of the r-wasm sources (see patches/README.md). One that is already applied
# is skipped. One that neither applies nor is applied is an error.
for patch in "$HERE"/patches/*.patch; do
  if git -C llvm-project apply --check "$patch" 2>/dev/null; then
    git -C llvm-project apply "$patch"
  elif ! git -C llvm-project apply --check -R "$patch" 2>/dev/null; then
    echo "ERROR: $(basename "$patch") does not apply" >&2
    exit 1
  fi
done

if [ ! -f build/build.ninja ]; then
  cmake -G Ninja -S llvm-project/llvm -B build \
    -DCMAKE_BUILD_TYPE=Release \
    -DLLVM_DEFAULT_TARGET_TRIPLE="wasm32-unknown-emscripten" \
    -DLLVM_TARGETS_TO_BUILD="WebAssembly" \
    -DLLVM_ENABLE_PROJECTS="clang;flang;mlir" \
    -DFLANG_INCLUDE_TESTS=OFF -DFLANG_ENABLE_FLANG_RT=OFF \
    -DLLVM_INCLUDE_TESTS=OFF -DLLVM_INCLUDE_BENCHMARKS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF \
    -DCLANG_INCLUDE_TESTS=OFF \
    -DLLVM_ENABLE_ZSTD=OFF -DLLVM_ENABLE_ZLIB=OFF -DLLVM_ENABLE_LIBXML2=OFF \
    ${LLVM_CMAKE_ARGS:-}
fi
TERM=dumb cmake --build build --target flang

if [ ! -f build-rt/build.ninja ]; then
  emcmake cmake -G Ninja -S llvm-project/runtimes -B build-rt \
    -DCMAKE_BUILD_TYPE=Release \
    -DLLVM_BINARY_DIR="$TC/build" \
    -DLLVM_ENABLE_RUNTIMES=flang-rt \
    -DLLVM_DEFAULT_TARGET_TRIPLE=wasm32-unknown-emscripten \
    -DCMAKE_Fortran_COMPILER="$FLANG" \
    -DCMAKE_Fortran_COMPILER_WORKS=yes \
    -DFLANG_RT_INCLUDE_TESTS=OFF \
    -DFLANG_RT_FORTRAN_MODULES=ON
fi
TERM=dumb cmake --build build-rt
mkdir -p wasm/lib build/include/flang
cp build-rt/lib/clang/*/lib/wasm32-unknown-emscripten/libflang_rt.runtime.a "$RTLIB"
# Intrinsic modules (iso_c_binding, ieee_arithmetic, ...) go where flang looks for them.
cp build-rt/lib/clang/*/finclude/flang/wasm32-unknown-emscripten/*.mod build/include/flang/

# The compiler driver and what CMake based packages need go along with the compiler.
cp "$HERE/emflang" build/bin/emflang
mkdir -p share/cmake
cp "$HERE/cmake/seed_fortran_c_interface.cmake" share/cmake/

echo "Fortran compiler: $FLANG"
echo "Runtime library:  $RTLIB"
