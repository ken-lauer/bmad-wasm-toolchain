! CHARACTER arguments of BIND(C) procedures, in both directions: no hidden length is passed.
module c_string_mod
  use iso_c_binding
  implicit none
  interface
    function c_strlen(s) bind(c) result(n)
      import
      character(kind=c_char) :: s(*)
      integer(c_int) :: n
    end function
    subroutine c_fill(buf, n) bind(c)
      import
      character(kind=c_char) :: buf(*)
      integer(c_int), value :: n
    end subroutine
    function c_call_f() bind(c) result(n)
      import
      integer(c_int) :: n
    end function
  end interface
contains
  function f_count(s, n) bind(c) result(k)
    character(kind=c_char) :: s(*)
    integer(c_int), value :: n
    integer(c_int) :: k
    integer i
    k = 0
    do i = 1, n
      if (s(i) == 'a') k = k + 1
    enddo
  end function
  subroutine f_show(s) bind(c)
    character(kind=c_char) :: s(*)
    integer i
    i = 1
    do while (s(i) /= c_null_char)
      i = i + 1
    enddo
    print *, 'f_show: ', s(1:i-1)
  end subroutine
end module

program c_string
  use c_string_mod
  implicit none
  character(20) :: buf
  character(:), allocatable :: dyn
  procedure(f_count), pointer :: fp
  integer i1, i2
  dyn = 'hello'
  i1 = c_strlen('four' // c_null_char)
  i2 = c_strlen(dyn // c_null_char)
  print *, i1, i2
  buf = ''
  call c_fill(buf, 20)
  print *, buf(1:6)
  i1 = c_call_f()
  i2 = f_count('banana', 6)
  print *, i1, i2
  fp => f_count
  i1 = fp('aaa', 3)
  print *, i1
end program
