# Global ARG
# RISC-V GNU Toolchain dependency
ARG RISCV_GNU_DEP="autoconf automake autotools-dev curl python3 python3-pip \
  libmpc-dev libmpfr-dev libgmp-dev gawk build-essential bison flex texinfo gperf \
  libtool patchutils bc zlib1g-dev libexpat-dev ninja-build git cmake libglib2.0-dev"
# Verilator dependency
ARG VERILATOR_DEP="git help2man perl python3 make autoconf g++ flex bison ccache \
  libgoogle-perftools-dev numactl perl-doc"

# First Stage -> Clone and Compile RISC-V-GNU-Toolchain and Verilator
FROM ubuntu:latest as stage_build_tools
ARG RISCV_GNU_DEP
ARG VERILATOR_DEP

RUN apt-get update && apt-get -y install ${RISCV_GNU_DEP} ${VERILATOR_DEP}
# Install RISC-V GNU Toolchain
RUN git clone https://github.com/riscv/riscv-gnu-toolchain riscv-gnu && \
  cd riscv-gnu && \
  ./configure --prefix=/riscv --enable-multilib &&\
  make -j `nproc`
# # Install Verilator
RUN git clone https://github.com/verilator/verilator && \
  cd verilator && \
  git checkout stable && \
  autoconf && \
  ./configure --prefix=/opt/verilator && \
  make -j `nproc` && \
  make install

# Final Stage
FROM ubuntu:latest as stage_final
ARG RISCV_GNU_DEP
ARG VERILATOR_DEP
# RUN mkdir -p /opt/riscv && mkdir -p /opt/verilator
COPY --from=stage_build_tools /riscv /opt/riscv
COPY --from=stage_build_tools /opt/verilator /opt/verilator
# # set PATH to include RISC-V GNU Toolchain and Verilator
ENV PATH="/opt/riscv/bin:$PATH"
ENV PATH="/opt/verilator/bin:$PATH"

# set time zone
ENV TZ="Asia/Taipei"
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
# setup current user (argument USERNAME is passed when buiding the image)
ARG USERNAME UID GID
RUN useradd -ms /bin/bash -u ${UID} ${USERNAME} && \
  usermod -aG sudo ${USERNAME} && \
  echo "${USERNAME}:1234" | chpasswd

# basic packages
ARG BASIC="sudo git vim build-essential curl wget tar unzip make \
  gtkwave libreadline-dev x11-utils x11-apps man-db python3 python3-pip"
# Install necessary packages
RUN apt-get update && \
  apt-get install -y ${BASIC} ${RISCV_GNU_DEP} ${VERILATOR_DEP} \
  && apt-get clean && rm -rf /var/lib/apt/lists/*
# unminimize the unbuntu base image
RUN yes | unminimize

# Create a directory named "workspace" under the home directory of the user
RUN mkdir /home/${USERNAME}/workspace && \
  chown -R ${UID}:${UID} /home/$USERNAME/workspace
# Set up directory for mounting
VOLUME /home/${USERNAME}/workspace

# Start bash shell when starting the container
USER ${USERNAME}
WORKDIR /home/${USERNAME}/workspace
CMD ["/bin/bash"]
