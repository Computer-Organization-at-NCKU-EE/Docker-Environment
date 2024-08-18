# First Stage -> Clone and Compile RISC-V-GNU-Toolchain and Verilator
FROM ubuntu:latest

# ARGs
ARG BASIC="zsh sudo git vim build-essential curl wget tar unzip make \
  gtkwave libreadline-dev x11-utils x11-apps man-db python3 python3-pip"
ARG RISCV_GNU_DEP="autoconf automake autotools-dev curl python3 python3-pip \
  libmpc-dev libmpfr-dev libgmp-dev gawk build-essential bison flex texinfo gperf \
  libtool patchutils bc zlib1g-dev libexpat-dev ninja-build git cmake libglib2.0-dev"
ARG VERILATOR_DEP="git help2man perl python3 make autoconf g++ flex bison ccache \
  libgoogle-perftools-dev numactl perl-doc"

# Basic setup
RUN yes | unminimize && apt-get update && apt-get -y install ${BASIC} ${RISCV_GNU_DEP} ${VERILATOR_DEP} && apt-get clean && rm -rf /var/lib/apt/lists/*
# Install RISC-V GNU Toolchain
RUN ln -s /usr/bin/python3 /usr/bin/python && \
  git clone https://github.com/riscv/riscv-gnu-toolchain /opt/riscv && \
  cd /opt/riscv && \
  ./configure --prefix=/opt/riscv-gnu-toolchain --disable-gdb --with-multilib-generator="rv64i-lp64--;rv64im-lp64--" &&\
  make -j `nproc` && \
  rm -rf /opt/riscv
# # Install Verilator
RUN git clone https://github.com/verilator/verilator /opt/_verilator && \
  cd /opt/_verilator && \
  git checkout stable && \
  autoconf && \
  ./configure --prefix=/opt/verilator && \
  make -j `nproc` && \
  make install && \
  rm -rf /opt/_verilator

# # set PATH to include RISC-V GNU Toolchain and Verilator
ENV PATH="/opt/riscv-gnu-toolchain/bin:$PATH"
ENV PATH="/opt/verilator/bin:$PATH"

# set time zone
ENV TZ="Asia/Taipei"
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
# set current user 
RUN groupadd -g 1234 co2024 && \ 
  useradd -ms /bin/bash -u 1234 -g 1234 co2024 && \
  usermod -aG sudo co2024 && \
  echo "co2024:0000" | chpasswd

# Create a directory named "workspace" under the home directory of the user
RUN mkdir /home/co2024/workspace && \
  chown -R 1234:1234 /home/co2024/workspace
# Set up directory for mounting
VOLUME /home/co2024/workspace

# Start bash shell when starting the container
USER co2024
WORKDIR /home/co2024/workspace
CMD ["/bin/bash"]
