! One call into each of the libraries.
module libs_mod
  use iso_c_binding
  implicit none
contains
  function integrand(x, params) bind(c) result(y)
    real(c_double), value :: x
    type(c_ptr), value :: params
    real(c_double) :: y
    y = x**2
  end function
end module

program libs
  use libs_mod
  use f95_lapack, only: la_gesv
  use fgsl
  use xraylib
  use hdf5
  implicit none
  include 'fftw3.f03'

  real(8) :: m(2, 2), b(2), m2(2, 2), b2(2, 1), result, abserr, data(4), back(4)
  integer :: ipiv(2), info, h5err
  type(fgsl_function) :: func
  type(fgsl_integration_workspace) :: work
  integer(fgsl_int) :: status
  complex(c_double_complex) :: z(8)
  type(c_ptr) :: plan
  integer(hid_t) :: file_id, space_id, set_id
  integer(hsize_t) :: dims(1)

  ! LAPACK and LAPACK95: solve the same 2 x 2 system.
  m = reshape([2d0, 1d0, 1d0, 3d0], [2, 2])
  b = [3d0, 5d0]
  m2 = m
  b2(:, 1) = b
  call dgesv(2, 1, m, 2, ipiv, b, 2, info)
  call la_gesv(m2, b2)
  print '(a,4f8.4)', 'lapack   ', b, b2

  ! GSL through FGSL: an integral and a Bessel function.
  func = fgsl_function_init(integrand, c_null_ptr)
  work = fgsl_integration_workspace_alloc(100_fgsl_size_t)
  status = fgsl_integration_qag(func, 0d0, 3d0, 1d-10, 1d-10, 100_fgsl_size_t, 3, work, result, abserr)
  call fgsl_integration_workspace_free(work)
  call fgsl_function_free(func)
  print '(a,i2,2f10.6)', 'fgsl     ', status, result, fgsl_sf_bessel_jc0(1d0)

  ! FFTW: the transform of a constant is a single peak.
  z = 1
  plan = fftw_plan_dft_1d(8, z, z, FFTW_FORWARD, FFTW_MEASURE)
  z = 1
  call fftw_execute_dft(plan, z, z)
  call fftw_destroy_plan(plan)
  print '(a,2f8.4,es10.2)', 'fftw     ', real(z(1)), aimag(z(1)), maxval(abs(z(2:)))

  ! xraylib.
  print '(a,f10.4)', 'xraylib  ', AtomicWeight(26)

  ! HDF5: write a data set and read it back.
  data = [1d0, 2d0, 3d0, 4d0]
  dims = 4
  call h5open_f(h5err)
  call h5fcreate_f('libs.h5', H5F_ACC_TRUNC_F, file_id, h5err)
  call h5screate_simple_f(1, dims, space_id, h5err)
  call h5dcreate_f(file_id, 'data', H5T_NATIVE_DOUBLE, space_id, set_id, h5err)
  call h5dwrite_f(set_id, H5T_NATIVE_DOUBLE, data, dims, h5err)
  call h5dclose_f(set_id, h5err)
  call h5sclose_f(space_id, h5err)
  call h5fclose_f(file_id, h5err)
  call h5fopen_f('libs.h5', H5F_ACC_RDONLY_F, file_id, h5err)
  call h5dopen_f(file_id, 'data', set_id, h5err)
  call h5dread_f(set_id, H5T_NATIVE_DOUBLE, back, dims, h5err)
  call h5dclose_f(set_id, h5err)
  call h5fclose_f(file_id, h5err)
  call h5close_f(h5err)
  print '(a,i2,4f6.2)', 'hdf5     ', h5err, back
end program
