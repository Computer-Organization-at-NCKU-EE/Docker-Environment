# Use Ubuntu as base image
FROM ubuntu:latest

USER root
# set time zone
ENV TZ="Asia/Taipei"
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
# setup current user (argument U_NAME is passed when buiding the image)
ARG U_NAME UID
RUN useradd -ms /bin/bash -u ${UID} ${U_NAME} && \
  usermod -aG sudo ${U_NAME} && \
  echo "${U_NAME}:1234" | chpasswd

# basic packages
ENV BASIC="sudo git vim build-essential curl wget tar unzip make cmake \
  autoconf automake bison flex gtkwave libreadline-dev x11-utils x11-apps man-db"
# RISC-V GNU Toolchain dependency
ENV RISCV_GNU_DEP="autoconf automake autotools-dev curl python3 python3-pip \
  libmpc-dev libmpfr-dev libgmp-dev gawk build-essential bison flex texinfo gperf \
  libtool patchutils bc zlib1g-dev libexpat-dev ninja-build git cmake libglib2.0-dev"
# Verilator dependency
ENV VERILATOR_DEP="git help2man perl python3 make autoconf g++ flex bison ccache \
  libgoogle-perftools-dev numactl perl-doc"
# Install necessary packages
RUN apt-get update && \
  apt-get install -y ${BASIC} ${RISCV_GNU_DEP} ${VERILATOR_DEP} \
  && apt-get clean && rm -rf /var/lib/apt/lists/*

# # prepare to install other tools
# WORKDIR /tmp
# # Install RISC-V GNU Toolchain
# ENV RISCV=/opt/riscv
# RUN git clone https://github.com/riscv/riscv-gnu-toolchain riscv-gnu && \
#   cd riscv-gnu && \
#   ./configure --prefix=${RISCV} --enable-multilib &&\
#   make -j `nproc`
# # Install Verilator
# ENV VERILATOR_ROOT=/opt/verilator
# RUN git clone https://github.com/verilator/verilator && \
#   cd verilator && \
#   git checkout stable && \
#   autoconf && \
#   ./configure --prefix=${VERILATOR_ROOT} && \
#   make -j `nproc` && \
#   make install
# # set system PATH and clean all temporary files
# RUN rm -rf /tmp/* && ccache --cleanup
# # # set PATH to include RISC-V GNU Toolchain and Verilator
# ENV PATH="${RISCV}/bin:$PATH"
# ENV PATH="${VERILATOR_ROOT}/bin:$PATH"

# Create a directory named "workspace" under the home directory of the user
RUN mkdir /home/${U_NAME}/workspace && \
  chown -R ${UID}:${UID} /home/$U_NAME/workspace && \
  chmod 770 /home/$U_NAME/workspace
# Set up directory for mounting
VOLUME /home/${U_NAME}/workspace
# Start bash shell when starting the container
USER ${U_NAME}
WORKDIR /home/${U_NAME}/workspace
CMD ["/bin/bash"]
