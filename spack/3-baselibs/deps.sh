# build tools that are required in all cases
BASE_BUILDDEPS="cmake doxygen pkgconf py-setuptools"
# libraries that are required in all cases
BASE_LIBS="py-numpy py-pyyaml python"
# libraries that depend on MPI & are required in all cases
BASE_MPILIBS="py-mpi4py veloc libcatalyst+mpi^conduit~fortran~hdf5"
#TODO: in spack <0.21, libcatalyst bundles conduit instead of depending on it; switch back to a single list once our oldest spack has that dependency
BASE_MPILIBS_OLDSPACK="py-mpi4py veloc libcatalyst+mpi"
# libraries that are optional because embedded in PDI
OPT_LIBS="paraconf py-pybind11 spdlog"
# libraries that depend on MPI & are optional because embedded in PDI
OPT_MPILIBS="hdf5 netcdf-c"
