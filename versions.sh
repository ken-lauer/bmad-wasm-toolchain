# The versions of everything that goes into a release. Sourced by env.sh.

# https://github.com/r-wasm/llvm-project, branch "wasm" (LLVM 23.1.4 with WebAssembly support in flang).
LLVM_REPO=https://github.com/r-wasm/llvm-project
LLVM_COMMIT=c2d615152b29ddd6efab74ed8be773078d3f9595

# https://github.com/bmad-sim/bmad-external-packages: sources of the libraries.
LIBS_REPO=https://github.com/bmad-sim/bmad-external-packages
LIBS_COMMIT=a62e2133a853ab05a5e82eaded49366583dff410

# The runtime library and the libraries are compiled with this Emscripten, and what is built
# with the toolchain has to be linked with it.
EMSCRIPTEN_VERSION=7.0.1
