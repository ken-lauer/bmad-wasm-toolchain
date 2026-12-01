! BIND(C) derived types passed and returned by value, with size_t and long arguments.
program c_struct
  use iso_c_binding
  implicit none
  type, bind(c) :: pair
    real(c_double) re, im
  end type
  type, bind(c) :: handle
    type(c_ptr) p
  end type
  type, bind(c) :: mixed
    integer(c_int) a
    real(c_double) b
    character(c_char) c
  end type
  interface
    function c_conj(z) bind(c) result(r)
      import
      type(pair), value :: z
      type(pair) :: r
    end function
    function c_advance(h, n) bind(c) result(r)
      import
      type(handle), value :: h
      integer(c_size_t), value :: n
      type(handle) :: r
    end function
    function c_sum(m, k) bind(c) result(r)
      import
      type(mixed), value :: m
      integer(c_long), value :: k
      real(c_double) :: r
    end function
    function c_make(a) bind(c) result(r)
      import
      integer(c_int), value :: a
      type(mixed) :: r
    end function
  end interface
  type(pair) z
  type(handle) h
  type(mixed) m
  integer, target :: arr(4)
  z = c_conj(pair(1.5d0, 2.5d0))
  print *, z%re, z%im
  h%p = c_loc(arr(1))
  h = c_advance(h, 8_c_size_t)
  print *, transfer(h%p, 1_c_intptr_t) - transfer(c_loc(arr(1)), 1_c_intptr_t)
  m = c_make(4)
  print *, m%a, m%b, m%c, c_sum(m, 100_c_long)
end program
