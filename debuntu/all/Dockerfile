ARG DISTRO
ARG DISTRO_VERSION

FROM ${DISTRO}:${DISTRO_VERSION} AS pre_main

LABEL "org.opencontainers.image.source"="https://github.com/pdidev/test_env"

ARG DISTRO
ARG DISTRO_VERSION
ARG MPI

ENV DOCKERFILE_BASE=${DISTRO}
ENV DOCKERFILE_DISTRO=${DISTRO}
ENV DOCKERFILE_DISTRO_VERSION=${DISTRO_VERSION}
ENV HOME=/root
ENV container=docker

WORKDIR ${HOME}

COPY bash_run /bin/

SHELL ["/bin/bash", "-c"]
ENTRYPOINT ["/bin/bash_run"]
CMD ["bash", "-i"]

RUN set -ex \
 && if [ -f /etc/os-release ]; then . /etc/os-release; fi \
 && chmod +x /bin/bash_run \
 && export DEBIAN_FRONTEND=noninteractive \
 && apt-get update -y \
 && apt-get upgrade -y \
 && apt-get install -y --no-install-recommends \
            apt-transport-https \
            ca-certificates \
            curl \
 && echo "deb [ arch=amd64 ] https://repo.pdi.dev/pdi-main.${DISTRO} ${VERSION_CODENAME} main" > /etc/apt/sources.list.d/pdi.list \
 && curl --output /etc/apt/trusted.gpg.d/pdidev-archive-keyring.gpg https://repo.pdi.dev/pdi-main.${DISTRO}/pdidev-archive-keyring.gpg \
 && apt-get update -y \
 && if [[ "${MPI}" = openmpi ]]; then MPI4PY=python3-mpi4py; FLOWVR=flowvr; fi\
 && apt-get install -y --no-install-recommends \
            build-essential \
            cmake \
            doxygen \
            gfortran \
            libhdf5-${MPI}-dev \
            lib${MPI}-dev \
            libnetcdf-dev \
            libparaconf-dev \
            libspdlog-dev \
            libyaml-dev \
            "${MPI/openmpi/openmpi-bin}" \
            ${MPI4PY} \
            pdidev-archive-keyring \
            pkg-config \
            pybind11-dev \
            python3-dev \
            python3-numpy \
            python3-pip \
            python3-setuptools \
            python3-venv \
            python3-yaml \
            openssh-client \
 && apt-get purge -y curl \
 && apt-get autoremove -y \
 && apt-get clean -y \
 && apt-get autoclean -y \
 && useradd -d /home/ci -m -U ci \
 && rm -rf /var/lib/apt/lists/* \
 && rm -rf /run/nologin \
 && rm -rf /root/* \
 && [ -f ~/.profile ] && ( sed -i 's/mesg n/( tty -s \&\& mesg n || true )/g' ~/.profile || true )



# stage : VeloC download 
FROM pre_main AS velocdl

# install tools needed by VeloC install script 
RUN set -ex \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
        git \
        python3-wget \
        python3-bs4 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/src

# Clone VeloC repository
RUN git clone -b 'veloc-1.8' --single-branch --depth 1 \
            https://github.com/ECP-VeloC/veloc.git veloc

WORKDIR /opt/src/veloc

# Run VeloC install script 
RUN mkdir -p /opt/veloc \
      && ./auto-install.py /opt/veloc


# stage : catalyst builder
FROM pre_main AS builder_catalyst

RUN mkdir -p /opt
ENV HOME=/opt
WORKDIR ${HOME}

RUN set -ex \
&& export DEBIAN_FRONTEND=noninteractive \
&& apt-get update -y \
&& apt-get upgrade -y \
&& apt-get install -y --no-install-recommends \
        apt-transport-https \
        ca-certificates \
        git \
        ninja-build \
        curl \
&& rm -rf /var/lib/apt/lists/*

RUN <<EORUN
set -ex
CMAKE_MINIMAL_VERSION_FOR_CATALYST=3.26.0
rejected_cmake_version="$(printf "%s\n" "$(cmake --version | head -1 | cut -f3 -d" ")" "$CMAKE_MINIMAL_VERSION_FOR_CATALYST" | sort -V | head -1)"

if [ "${rejected_cmake_version}" = "${CMAKE_MINIMAL_VERSION_FOR_CATALYST}" ]; then
    cmake_exec=cmake
else
    curl -LfsSo cmake-bin.tar.gz "https://github.com/Kitware/CMake/releases/download/v"${CMAKE_MINIMAL_VERSION_FOR_CATALYST}"/cmake-"${CMAKE_MINIMAL_VERSION_FOR_CATALYST}"-linux-x86_64.tar.gz" \
    && echo "69b55523145b2e619f637e7766c413cb1b7de1f06269ea1eab4a655d59847d59  cmake-bin.tar.gz" | sha256sum --check --quiet
    tar -xf cmake-bin.tar.gz
    cmake_exec=${HOME}/cmake-${CMAKE_MINIMAL_VERSION_FOR_CATALYST}-linux-x86_64/bin/cmake
fi

git clone --branch v2.0.0 \
        --single-branch \
        --depth 1 \
        --recurse-submodules \
        --shallow-submodules \
        https://gitlab.kitware.com/paraview/catalyst.git \
        ${HOME}/catalyst_clone/
cd ${HOME}/catalyst_clone/
mkdir build

${cmake_exec} -GNinja -DCATALYST_BUILD_TESTING:BOOL=OFF \
    -DCATALYST_USE_MPI:BOOL=ON \
    -DCMAKE_INSTALL_PREFIX:PATH=/opt/catalyst/ \
    -S ${HOME}/catalyst_clone/ -B ${HOME}/catalyst_clone/build
${cmake_exec} --build ${HOME}/catalyst_clone/build  
${cmake_exec} --install ${HOME}/catalyst_clone/build
EORUN


# stage : kokkos builder
FROM pre_main AS builder_kokkos

ARG KOKKOS_VERSION=5.3.1

RUN set -ex \
&& export DEBIAN_FRONTEND=noninteractive \
&& apt-get update -y \
&& apt-get install -y --no-install-recommends \
        ca-certificates \
        git \
        ninja-build \
&& rm -rf /var/lib/apt/lists/*

RUN set -ex \
&& git clone --branch ${KOKKOS_VERSION} --single-branch --depth 1 \
        https://github.com/kokkos/kokkos.git /opt/src/kokkos \
&& cmake -GNinja \
        -S /opt/src/kokkos -B /opt/src/kokkos/build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_CXX_STANDARD=20 \
        -DCMAKE_CXX_EXTENSIONS=OFF \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
        -DKokkos_ENABLE_SERIAL=ON \
        -DKokkos_ENABLE_OPENMP=ON \
        -DKokkos_ENABLE_TESTS=OFF \
        -DKokkos_ENABLE_EXAMPLES=OFF \
        -DKokkos_ENABLE_DEPRECATED_CODE_4=OFF \
        -DCMAKE_INSTALL_PREFIX=/opt/kokkos \
&& cmake --build /opt/src/kokkos/build \
&& cmake --install /opt/src/kokkos/build


# stage : pre_main image with VeloC, Catalyst and Kokkos
FROM pre_main AS main
ARG DISTRO
ARG DISTRO_VERSION
ARG MPI

# add Kokkos
COPY --from=builder_kokkos /opt/kokkos /opt/kokkos
ENV Kokkos_ROOT=/opt/kokkos
# Kokkos warns when its OpenMP threads are not bound, they should not be in tests
ENV OMP_PROC_BIND=false

# add Catalyst
COPY --from=builder_catalyst /opt/catalyst /opt/catalyst
ENV catalyst_ROOT=/opt/catalyst/
RUN echo "/opt/catalyst/lib" > /etc/ld.so.conf.d/image_catalyst.conf \
&& ldconfig

COPY --from=velocdl /opt/veloc /opt/veloc

ENV veloc_ROOT=/opt/veloc 
ENV PDI_SYSTEM=${DISTRO}-${DISTRO_VERSION}
ENV PDI_COMPILER=gcc
ENV PDI_MPI=${MPI}
ENV PDI_LIBS=provided
RUN echo "/opt/veloc/lib" > /etc/ld.so.conf.d/veloc.conf \
&& ldconfig
# only required for openmpi but...
ENV OMPI_MCA_rmaps_base_oversubscribe=1
ENV PRTE_MCA_rmaps_default_mapping_policy=:oversubscribe
# force parallel HDF5 as first try (see #43)
ENV HDF5_DIR=/usr/lib/x86_64-linux-gnu/cmake/hdf5_${MPI}

ENV HOME=/home/ci
USER ci:ci
WORKDIR ${HOME}



# stage : PDI download for tests
FROM alpine/git AS pdidl

RUN git -C /root clone --recurse-submodules https://github.com/pdidev/pdi.git /root/pdi


# stage : test 
FROM main AS test

COPY --from=pdidl --chown=ci:ci /root/pdi /home/ci/pdi

RUN export VERBOSE=1 \
 && bash pdi/bin/build_and_run_all_tests



FROM main
