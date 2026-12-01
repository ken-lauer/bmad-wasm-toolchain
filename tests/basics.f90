! Derived types, allocatable strings, polymorphism, a common block and file I/O.
module basics_mod
  implicit none
  type shape
    real(8), allocatable :: x(:)
    character(:), allocatable :: name
  end type
  real(8) :: scale_factor
  common /basics_block/ scale_factor
contains
  subroutine show(a)
    class(shape), intent(in) :: a
    print '(a,3f8.3)', a%name, a%x * scale_factor
  end subroutine
end module

program basics
  use basics_mod
  implicit none
  type(shape) :: a
  character(40) :: line
  integer :: iu
  a%x = [1d0, 2d0, sqrt(3d0)]
  a%name = 'scaled: '
  scale_factor = 2
  call show(a)
  print *, selected_real_kind(15), selected_real_kind(20), len(a%name)
  open(newunit = iu, file = 'basics.txt')
  write(iu, '(a)') 'file io ok'
  close(iu)
  open(newunit = iu, file = 'basics.txt', status = 'old')
  read(iu, '(a)') line
  close(iu, status = 'delete')
  print *, trim(line)
end program
