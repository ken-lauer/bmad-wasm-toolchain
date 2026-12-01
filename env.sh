# Common settings for the build scripts. Source this file.
#
# BMAD_WASM_TOOLCHAIN: Directory where everything is built and installed. What is released
# (see package.sh) is marked with *:
#   llvm-project/         Patched LLVM sources.
#   build/                LLVM build tree.
# *   bin/flang           The Fortran compiler. bin/emflang: flang and emcc as one compiler driver.
# *   include/flang/      Intrinsic modules (iso_c_binding, ...) for wasm32.
#   build-rt/             Build tree of the Fortran runtime library.
# * wasm/lib/             Fortran runtime library compiled to WebAssembly.
# * share/                cmake/seed_fortran_c_interface.cmake, VERSION.
#   ext/                  Sources of the libraries (clone of bmad-external-packages).
#   deps-build/           Build trees of the libraries.
# * prefix/               The libraries: include/ (headers and Fortran modules) and lib/.

source "$(dirname "${BASH_SOURCE[0]}")/versions.sh"

export BMAD_WASM_TOOLCHAIN=${BMAD_WASM_TOOLCHAIN:-$HOME/.cache/bmad-wasm-toolchain}
TC=$BMAD_WASM_TOOLCHAIN
FLANG=$TC/build/bin/flang
RTLIB=$TC/wasm/lib/libflang_rt.runtime.a
EXT=$TC/ext
DEPS_BUILD=$TC/deps-build
PREFIX=$TC/prefix
JOBS=${JOBS:-$(getconf _NPROCESSORS_ONLN)}
FFLAGS_WASM="--target=wasm32-unknown-emscripten -O2"

# Compiler settings of the environment (EG an activated conda environment) are for native builds.
unset CC CXX FC F77 F90 AR LD RANLIB NM STRIP CFLAGS CXXFLAGS CPPFLAGS FFLAGS FCFLAGS LDFLAGS
unset SDKROOT MACOSX_DEPLOYMENT_TARGET CMAKE_ARGS CMAKE_PREFIX_PATH CONDA_BUILD_SYSROOT

for tool in emcc emar emcmake emconfigure cmake ninja node; do
  if ! command -v $tool >/dev/null; then
    echo "ERROR: $tool not found. Install emscripten, cmake, ninja and node." >&2
    return 1 2>/dev/null || exit 1
  fi
done
