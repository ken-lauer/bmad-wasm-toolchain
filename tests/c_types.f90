! The C types of wasm32 as Emscripten has them.
program c_types
  use iso_c_binding
  implicit none
  print *, 'int', c_int, 'long', c_long, 'long long', c_long_long
  print *, 'size_t', c_size_t, 'intptr_t', c_intptr_t, 'ptrdiff_t', c_ptrdiff_t
  print *, 'pointer bits', storage_size(c_null_ptr)
end program
