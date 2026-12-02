# Fortran to WebAssembly toolchain

A Fortran compiler that makes WebAssembly, and the numerical libraries that Bmad and programs
built on it need, compiled with it. Built here once and released as archives, since building the
compiler takes hours.

- **Compiler:** LLVM flang 23 from the R project's fork (https://github.com/r-wasm/llvm-project),
  with the patches in `patches/`. Linking is done by [Emscripten](https://emscripten.org).
- **Libraries:** BLAS, LAPACK, LAPACK95, GSL, FGSL, FFTW, xraylib, and HDF5 with its Fortran
  interface, in the versions of https://github.com/bmad-sim/bmad-external-packages.

The versions of everything are in `versions.sh`.

## Why the r-wasm fork of LLVM

flang in LLVM itself cannot make WebAssembly: it stops with `not yet implemented: target not
implemented` (tried with flang 23.1.6), since the part that fits calls to the conventions of a
machine has no wasm32 case. The fork adds it. It is small and what [webR](https://webr.r-wasm.org)
compiles the Fortran of R and its packages with:

- It is the LLVM release `llvmorg-23.1.4`, unchanged, plus six commits: the wasm32 target for
  flang, 32 bit `long`, array index and `C_PTR` types, common blocks in the linker, and a fix of
  a C declaration.
- GitHub shows it as some 23,000 commits behind `llvm/llvm-project`. That compares it with LLVM's
  development branch, which every release is that far behind: LLVM's own `release/23.x` is too.
  Against the releases it is 24 commits behind `llvmorg-23.1.5`.

The patches in `patches/` are what Bmad needed on top. Almost none of this is in LLVM yet, though
several pull requests there cover parts of it: `patches/README.md` lists them for each change.
Until they are merged, a newer flang means waiting for the fork to move to it, or moving these
eleven changes ourselves.

## Using a release

A release has two archives. Both unpack into `bmad-wasm-toolchain/`:

| Archive | Contents |
| --- | --- |
| `bmad-wasm-toolchain-<os>-<arch>.tar.zst` | The compiler for that machine, its intrinsic modules, the runtime library |
| `bmad-wasm-toolchain-libs.tar.zst` | The libraries. WebAssembly only, so the same for every machine |

```bash
base=https://github.com/ken-lauer/bmad-wasm-toolchain/releases/download/v0.1.0
for archive in bmad-wasm-toolchain-linux-x86_64 bmad-wasm-toolchain-libs; do
  curl -L "$base/$archive.tar.zst" | zstd -d | tar -xf -
done
T=$PWD/bmad-wasm-toolchain

$T/build/bin/flang -O2 -I$T/prefix/include -c prog.f90 -o prog.o
emcc prog.o $T/prefix/lib/liblapack.a $T/prefix/lib/libblas.a $T/wasm/lib/libflang_rt.runtime.a -o prog.js
node prog.js
```

The Linux compiler needs glibc 2.35 or newer (Ubuntu 22.04, Debian 12, Fedora 36, RHEL 10) and
nothing else from the system. There is no macOS compiler in the releases: build it from source.

Emscripten has to be installed, in the version that `bmad-wasm-toolchain/share/VERSION` names:
objects of different Emscripten versions do not always link.

| Path in `bmad-wasm-toolchain/` | |
| --- | --- |
| `build/bin/flang` | The compiler. It only compiles (`-c`): link with `emcc` |
| `build/bin/emflang` | flang and emcc as one compiler driver, for build systems that want one (`CMAKE_Fortran_COMPILER`) |
| `build/include/flang/` | Intrinsic modules. Found by flang without an option |
| `wasm/lib/libflang_rt.runtime.a` | The Fortran runtime library. Has to be on every link line |
| `prefix/include/`, `prefix/lib/` | Headers, Fortran modules and static archives of the libraries |
| `share/cmake/seed_fortran_c_interface.cmake` | For CMake packages that use `FortranCInterface` (see the file) |
| `share/VERSION` | What the release was built from |

## What to know when compiling for WebAssembly

- **A call has to match the function it calls exactly.** Elsewhere a call with a missing or an
  extra argument, or a wrong integer size, often works by luck. In WebAssembly the linker only
  warns (`function signature mismatch`) and the call traps when it runs. Read the link warnings, or
  link with `-Wl,--fatal-warnings`. Typical causes: a procedure with optional arguments called
  without an explicit interface, a C prototype that differs from the Fortran interface.
- **32 bit.** `c_long`, `c_size_t` and pointers are 32 bit, and memory ends at 4 GB.
- **No quad precision:** `selected_real_kind(20)` is -1.
- **One thread:** no OpenMP, no MPI.
- **Stack:** Emscripten's default is 64 kB. Fortran programs want far more (`-sSTACK_SIZE=...`).
- **FFTW:** only the modern interface (`fftw3.f03`) is built, not the legacy `dfftw_*` routines.
- **HDF5** is built without zlib: compressed data sets cannot be read.
- **FGSL** declares some GSL functions differently from what they are in GSL 2.7, so calling
  these traps: `gsl_cdf_pascal_P`, `gsl_cdf_pascal_Q`, `gsl_filter_median`, `gsl_filter_rmedian`,
  `gsl_linalg_COD_unpack`, `gsl_multifit_linear_gcv_min`, `gsl_ran_binomial`, `gsl_ran_pascal`,
  `gsl_ran_pascal_pdf`, `gsl_sum_levin_u_free`, `gsl_sum_levin_utrunc_free`.

## Building

Needs a C++ compiler, cmake (newer than 3.22: CI uses 3.31), ninja, python3, zstd, node and Emscripten (`emcc`)
on the `PATH`.

```bash
./build_toolchain.sh     # The compiler and its runtime. Hours on a small machine, 15 GB of disk.
./build_libs.sh          # The libraries. Minutes.
tests/run.sh             # Compiles, links and runs the test programs with node.
./package.sh             # The release archives, in dist/.
```

Everything is built in `$BMAD_WASM_TOOLCHAIN` (default `~/.cache/bmad-wasm-toolchain`), which is
also a usable toolchain directory as it is. The scripts can be run again after a change: only
what the change affects is rebuilt.

The workflow `.github/workflows/build.yml` does the same on every push, and publishes the
archives as a release for a tag `v*`. Set the repository variable `BUILD_RUNNERS` to choose the
runners (see the workflow).

## Maintaining

- **New LLVM:** set `LLVM_COMMIT` in `versions.sh` to a newer commit of the r-wasm branch. A patch
  that is already in the sources is skipped, one that no longer applies stops the build:
  `patches/README.md` says what each is for and when it can go.
- **New Emscripten:** set `EMSCRIPTEN_VERSION`. Everything built with the toolchain has to move
  to it at the same time.
- **Tests:** `tests/run.sh` links with warnings as errors, which is what catches a compiler that
  calls the runtime library or C with a wrong signature. Add a test with `UPDATE=1 tests/run.sh name`
  and check the `.out` file it writes.

## License

The scripts, patches and tests here are under the Apache License v2.0 with LLVM Exceptions
(`LICENSE`), as LLVM is. The release archives contain software under other licenses: the compiler
is LLVM, and each library keeps its own license. GSL, FGSL and FFTW are under the GPL, which
matters for what is linked with them and distributed.
