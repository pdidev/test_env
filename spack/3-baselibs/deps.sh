# build tools that are required in all cases
BASE_BUILDDEPS="cmake doxygen pkgconf py-setuptools"
# libraries that are required in all cases
BASE_LIBS="py-numpy py-pyyaml python"
if ( spack versions --safe kokkos 2>/dev/null | grep -qE '(^|[[:space:]])5\.[0-9]' )
then
  BASE_LIBS="${BASE_LIBS} kokkos@5:+openmp cxxstd=20"
fi
# libraries that depend on MPI & are required in all cases
#TODO: spack < 0.22 does not bundle libcatalyst 2.0 required by our plugin, switch back to a single line when we move above it
if ( spack --version | grep -qs '^1\.' )
then
  BASE_MPILIBS="py-mpi4py veloc libcatalyst+mpi^conduit~fortran~hdf5~parmetis"
else
  BASE_MPILIBS="py-mpi4py veloc"
fi
# libraries that are optional because embedded in PDI
OPT_LIBS="paraconf py-pybind11 spdlog"
# libraries that depend on MPI & are optional because embedded in PDI
OPT_MPILIBS="hdf5 netcdf-c"
