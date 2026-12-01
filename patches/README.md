# Patches for the WebAssembly Fortran compiler

Applied by `build_toolchain.sh` on top of https://github.com/r-wasm/llvm-project (branch `wasm`).
One that is already in the sources is skipped, so a patch drops out by itself once the fork has it.

Each was checked against the pull requests of https://github.com/llvm/llvm-project on 2026-12-01.
Where one makes the same change, its code is used here as it is, so that nothing changes for us
when it is merged. None of them was merged then.

| Patch | Upstream | Code |
| --- | --- | --- |
| `flang-bind-c-character.patch` | [#240035](https://github.com/llvm/llvm-project/pull/240035) (open), also [#224582](https://github.com/llvm/llvm-project/pull/224582) (open) | From #240035 |
| `flang-nint-llround.patch` | [#224580](https://github.com/llvm/llvm-project/pull/224580) (open) | From #224580 |
| `flang-wasm32-bind-c-struct.patch` | Nothing. Would follow [#226427](https://github.com/llvm/llvm-project/pull/226427) (open) | Ours |
| `flang-iso_c_binding-wasm32.patch` | Nothing | Ours |
| `flang-host-independent-runtime-types.patch` | Nothing | Ours |

The tests of the pull requests are left out: only the changes under `flang/lib` are taken.

## What they are for

- `flang-bind-c-character.patch`: flang passes the hidden length of a `CHARACTER` argument also
  to `BIND(C)` procedures. That is harmless elsewhere, but in WebAssembly a call whose signature
  differs from the callee does not link (it traps at run time). The length is left out.
  #240035 does this where calls are fitted to the target, for every target. #224582 does it
  earlier, where the interface of the procedure is lowered: either one fixes it.
- `flang-nint-llround.patch`: `NINT` with a 64 bit result was compiled to C's `lround`, which
  returns a `long`. That is 32 bit on wasm32, and the module then fails validation. It is
  `llround` now, which is 64 bit on every target. Nothing in Bmad or Tao has such a `NINT`;
  Lucifer and toml-f do.
- `flang-wasm32-bind-c-struct.patch`: passing and returning `BIND(C)` derived types by value
  (needed by FGSL), following the C ABI used by Emscripten: a struct with a single scalar
  member is passed as that scalar, any other in memory. It extends the wasm32 target that the
  fork adds. #226427 proposes that target for LLVM itself, also without derived types: this
  patch would be the follow up to it.
- `flang-iso_c_binding-wasm32.patch`: `c_long` and `c_size_t` (and so `c_intptr_t`,
  `c_ptrdiff_t`) are 32 bit on wasm32. Without this, calls to C functions taking these types
  have the wrong signature. The patch changes them for every target, which is fine in a
  compiler that only makes wasm32, but not for LLVM itself: there it has to depend on the
  target, as [#172034](https://github.com/llvm/llvm-project/pull/172034) (merged) did for
  `c_long` on Windows. [#226470](https://github.com/llvm/llvm-project/pull/226470) (open)
  defines the `__wasm32__` macro that this needs.
- `flang-host-independent-runtime-types.patch`: flang works out how to call its runtime library
  from the C++ types of the runtime functions *as they are on the machine that builds the
  compiler*. On Linux `std::int64_t` is `long` and `std::uint64_t` is `unsigned long`, the same
  types as `long` and `std::size_t`, which the fork makes 32 bit. A compiler built on Linux then
  called runtime functions that take 64 bit integers (`INQUIRE`, `SIZE`, `SCALE`, ...) with 32 bit
  arguments, and Tao trapped at startup. A compiler built on macOS was fine, since the types
  differ there. With the patch the calls are the same wherever the compiler is built: this was
  checked by comparing the runtime calls that a Linux and a macOS build of the compiler emit for
  all of Bmad. `tests/run.sh` guards it: the test programs are linked with signature mismatches
  as errors. Not covered, since nothing here uses them: the `UNSIGNED` reductions and the
  `malloc`/`free` extensions. It patches what the fork changed, so it has no place in LLVM as it
  is: [#226424](https://github.com/llvm/llvm-project/pull/226424) (open) is where the width of
  these types on a 32 bit target is being settled there.

## The commits of the fork

For reference, where the six commits that the fork adds to LLVM 23.1.4 stand upstream:

| Fork commit | Upstream |
| --- | --- |
| Add wasm32 target to flang | [#226427](https://github.com/llvm/llvm-project/pull/226427) (open) |
| Use i32 for index type in flang runtime | [#226424](https://github.com/llvm/llvm-project/pull/226424) (open), a different approach |
| Use i32 for long in MLIR | Nothing found |
| Use i32 for C_PTR and C_FUNPTR addresses | Nothing found |
| Implement support for Common symbols | [#199303](https://github.com/llvm/llvm-project/pull/199303) (merged 2026-08, after 23.1.4 branched) |
| Fix complex reduction C++ declarations | [#235833](https://github.com/llvm/llvm-project/pull/235833) (open) |
