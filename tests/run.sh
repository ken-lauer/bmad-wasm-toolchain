#!/bin/bash
#
# Test the toolchain: each tests/<name>.f90 (with <name>.c, if there is one) is compiled without
# and with optimization, linked, run with node, and its output compared with <name>.out.
#
# Linking fails on any warning. That is how a wrong call signature shows: in WebAssembly a call
# that does not match the function it calls is only a link warning, and a trap when it runs.
#
# Usage: tests/run.sh [name ...]       Default is every test.
#        UPDATE=1 tests/run.sh         Writes the .out files instead of comparing with them.

set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/../env.sh"

LIBS="libxrlf03.a libxrl.a libfgsl.a libgsl.a libgslcblas.a liblapack95.a liblapack.a libblas.a
  libfftw3.a libhdf5_hl_fortran.a libhdf5_hl_f90cstub.a libhdf5_fortran.a libhdf5_f90cstub.a
  libhdf5_hl.a libhdf5.a"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

if [ $# -eq 0 ]; then
  set -- $(cd "$HERE" && ls *.f90 | sed 's/\.f90$//')
fi

failed=0
for name in "$@"; do
  for opt in -O0 -O2; do
    objects=("$name.o")
    libs=()
    ok=1
    "$FLANG" $opt -I"$PREFIX/include" -c "$HERE/$name.f90" -o "$name.o" > "$name.log" 2>&1 || ok=0
    if [ -f "$HERE/$name.c" ]; then
      emcc $opt -c "$HERE/$name.c" -o "${name}_c.o" >> "$name.log" 2>&1 || ok=0
      objects+=("${name}_c.o")
    fi
    strict=-Wl,--fatal-warnings
    if [ "$name" = libs ]; then
      for lib in $LIBS; do libs+=("$PREFIX/lib/$lib"); done
      # FGSL declares a few GSL functions differently from what they are (see README.md).
      strict=
    fi
    if [ $ok = 1 ]; then
      emcc $opt "${objects[@]}" ${libs[@]+"${libs[@]}"} "$RTLIB" $strict -sALLOW_MEMORY_GROWTH=1 \
        -sSTACK_SIZE=1048576 -o "$name.js" >> "$name.log" 2>&1 || ok=0
    fi
    if [ $ok = 1 ]; then
      node "$name.js" > "$name.txt" 2>> "$name.log" || ok=0
    fi
    if [ $ok = 1 ] && [ "${UPDATE:-0}" = 1 ] && [ $opt = -O0 ]; then
      cp "$name.txt" "$HERE/$name.out"
    fi
    if [ $ok = 1 ] && ! diff "$HERE/$name.out" "$name.txt" >> "$name.log" 2>&1; then
      ok=0
    fi
    if [ $ok = 1 ]; then
      echo "ok   $name $opt"
    else
      echo "FAIL $name $opt"
      sed 's/^/     /' "$name.log" | grep -v 'keepRuntimeAlive' | tail -25
      failed=1
    fi
  done
done
exit $failed
