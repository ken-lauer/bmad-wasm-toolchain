! Calls into the Fortran runtime library that take or return 64 bit integers or array indexes.
! A compiler that gets one of their signatures wrong fails to link this (see run.sh), or traps.
program runtime_calls
  implicit none
  real(8), allocatable :: a(:,:), s(:,:)
  real(8), pointer :: p(:), q(:,:)
  real(8), target :: t(12)
  integer :: i, n, iu, dim
  integer(8) :: big, pos
  logical :: op, ex
  character(20) :: acc
  integer, allocatable :: idx(:)

  dim = 2
  allocate(a(-2:3, 5), p(7))
  a = 0
  print *, lbound(a), ubound(a), size(a, dim), lbound(a, dim), ubound(a, dim), size(p)
  print *, size(a, dim, kind = 8), shape(a, kind = 8)

  t = [(i, i = 1, 12)]
  q(0:2, -1:2) => t
  print *, lbound(q), ubound(q), q(2, 2)

  print *, scale(1d0, 3), scale(1.5, 2), exponent(8d0), set_exponent(1d0, 4), nearest(1d0, 1d0) > 1d0
  big = nint(3d9, kind = 8)
  print *, big, nint(2.5d0), ceiling(2.1d0, kind = 8), floor(-2.1d0, kind = 8)

  n = 3
  s = spread([1d0, 2d0], 1, n)
  print *, shape(s), sum(s), maxloc([3, 9, 4]), minval([3, 9, 4]), count([.true., .false., .true.])

  idx = [3, 1, 2]
  idx(idx) = [10, 20, 30]
  print *, idx
  where (a(:, 1) < 1) a(:, 1) = [(i, i = 1, 6)]
  forall (i = 1:5) a(i - 2, 2) = i
  print *, a(:, 1), a(:, 2)

  inquire(unit = 37, opened = op)
  inquire(file = 'no_such_file', exist = ex)
  open(newunit = iu, file = 'runtime_calls.bin', access = 'stream', form = 'unformatted')
  write(iu) big, a
  inquire(unit = iu, pos = pos, access = acc, opened = ex)
  close(iu, status = 'delete')
  print *, op, ex, pos, trim(acc)

  deallocate(a)
  allocate(a(2:n, 0:1))
  a = reshape([1d0, 2d0, 3d0, 4d0], shape(a))
  print *, lbound(a, kind = 8), transpose(a), matmul(a, [1d0, 1d0]), dot_product(a(:, 0), a(:, 1))
  call system_clock(count = big)
  print *, big > 0, index('abcabc', 'c', back = .true.), repeat('ab', 3), len_trim('ab   ')
end program
