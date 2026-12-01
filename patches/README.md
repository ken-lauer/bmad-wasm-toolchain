# Patches for the WebAssembly Fortran compiler

Applied by `build_toolchain.sh` on top of https://github.com/r-wasm/llvm-project (branch `wasm`).

- `flang-iso_c_binding-wasm32.patch`: `c_long` and `c_size_t` (and so `c_intptr_t`, `c_ptrdiff_t`)
  are 32 bit on wasm32. Without this, calls to C functions taking these types have the wrong signature.
- `flang-wasm32-bind-c-struct.patch`: passing and returning `BIND(C)` derived types by value
  (needed by FGSL), following the C ABI used by Emscripten.
- `flang-wasm32-bind-c-character.patch`: flang passes the hidden length of a `CHARACTER` argument
  also to `BIND(C)` procedures. That is harmless elsewhere, but in WebAssembly a call whose signature
  differs from the callee does not link (it traps at run time). The length is left out for wasm.
- `flang-nint-llround.patch`: `NINT` with a 64 bit result was compiled to C's `lround`, which returns
  a `long`. That is 32 bit on wasm32, and the module then fails validation. It is `llround` now,
  which is 64 bit on every target. Nothing in Bmad or Tao has such a `NINT`; Lucifer and toml-f do.
  The same change is proposed upstream as https://github.com/llvm/llvm-project/pull/224580 (open on
  2026-11-25). Drop this patch once the r-wasm branch carries it: `build_toolchain.sh` skips a patch
  that no longer applies.
- `flang-host-independent-runtime-types.patch`: flang works out how to call its runtime library
  from the C++ types of the runtime functions *as they are on the machine that builds the compiler*.
  On Linux `std::int64_t` is `long` and `std::uint64_t` is `unsigned long`, the same types as `long`
  and `std::size_t`, which the r-wasm patches make 32 bit. A compiler built on Linux then called
  runtime functions that take 64 bit integers (`INQUIRE`, `SIZE`, `SCALE`, ...) with 32 bit arguments,
  and Tao trapped at startup. A compiler built on macOS was fine, since the types differ there.
  With the patch the calls are the same wherever the compiler is built: this was checked by
  comparing the runtime calls that a Linux and a macOS build of the compiler emit for all of Bmad.
  `tests/run.sh` guards it: the test programs are linked with signature mismatches as errors. Not covered, since nothing
  here uses them: the `UNSIGNED` reductions and the `malloc`/`free` extensions.
