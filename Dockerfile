FROM ubuntu:24.04

# ARGs
ARG BASIC="zsh sudo git vim build-essential curl wget tar unzip make \
  gtkwave libreadline-dev x11-utils x11-apps man-db python3 python3-pip \
  clangd-18 clang-format software-properties-common valgrind"
ARG RISCV_GNU_DEP="autoconf automake autotools-dev curl python3 python3-pip \
  libmpc-dev libmpfr-dev libgmp-dev gawk build-essential bison flex texinfo gperf \
  libtool patchutils bc zlib1g-dev libexpat-dev ninja-build git cmake libglib2.0-dev"
ARG VERILATOR_DEP="git help2man perl python3 make autoconf g++ flex bison ccache \
  libgoogle-perftools-dev numactl perl-doc"

# Basic setup (including helix editor)
ENV TZ="Asia/Taipei"
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
# RUN yes | unminimize && \
RUN apt-get update && \
    apt-get -y install ${BASIC} ${RISCV_GNU_DEP} ${VERILATOR_DEP} && \
    apt-add-repository ppa:maveonair/helix-editor && apt-get update && apt-get install -y helix && \
    apt-get clean && rm -rf /var/lib/apt/lists/*
# Install RISC-V GNU Toolchain
RUN ln -s /usr/bin/python3 /usr/bin/python && \
    git clone https://github.com/riscv/riscv-gnu-toolchain /opt/riscv && \
    cd /opt/riscv && \
    # ./configure --prefix=/opt/riscv-gnu-toolchain --disable-gdb --with-multilib-generator="rv64i-lp64--;rv64im-lp64--" &&\
    ./configure --prefix=/opt/riscv-gnu-toolchain --disable-gdb --disable-multilib --with-arch=rv64i --with-abi=lp64 &&\
    make -j `nproc` && \
    rm -rf /opt/riscv
# Install Verilator
RUN git clone https://github.com/verilator/verilator /opt/_verilator && \
    cd /opt/_verilator && \
    git checkout stable && \
    autoconf && \
    ./configure --prefix=/opt/verilator && \
    make -j `nproc` && \
    make install && \
    rm -rf /opt/_verilator
# Install verible and veridian LSP for SystemVerilog
RUN wget https://github.com/chipsalliance/verible/releases/download/v0.0-3752-g8b64887e/verible-v0.0-3752-g8b64887e-linux-static-x86_64.tar.gz && \
    tar zxvf verible-v0.0-3752-g8b64887e-linux-static-x86_64.tar.gz && \
    mv verible-v0.0-3752-g8b64887e /opt/verible && chmod -R 755 /opt/verible && rm -rf verible-v0.0-3752-g8b64887e-linux-static-x86_64.tar.gz && \
    wget https://github.com/vivekmalneedi/veridian/releases/download/nightly/veridian-ubuntu-22.04.tar.gz && \
    tar zxvf veridian-ubuntu-22.04.tar.gz && \
    mv veridian /usr/local/bin && rm veridian-ubuntu-22.04.tar.gz
# Install Zellij (like TMux)
RUN wget https://github.com/zellij-org/zellij/releases/download/v0.40.1/zellij-x86_64-unknown-linux-musl.tar.gz && \
    tar xvf zellij*.tar.gz && mv zellij /usr/local/bin && \
    rm zellij*.tar.gz

# setup binary search path
ENV PATH="/opt/riscv-gnu-toolchain/bin:$PATH"
ENV PATH="/opt/verilator/bin:$PATH"
ENV PATH="/opt/verible/bin:$PATH"

# set current user 
RUN groupadd -g 1234 co2024 && \ 
    useradd -ms /bin/bash -u 1234 -g 1234 co2024 && \
    usermod -aG sudo co2024 && \
    echo "co2024:1234" | chpasswd
# setup z shell and oh-my-zsh
ENV ZSH_CUSTOM=/home/co2024/.oh-my-zsh/custom
RUN export ZSH=/home/co2024/.oh-my-zsh && \
    echo "y" | sh -c "$(wget https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh -O -)" && \
    git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM}/plugins/zsh-autosuggestions && \
    git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM}/plugins/zsh-syntax-highlighting
# install useful tools for command-line
RUN apt-get update && apt-get install -y tldr fzf lsd bat fd-find silversearcher-ag && apt-get clean && apt-get autoclean && \
    wget https://github.com/AlDanial/cloc/releases/download/v2.00/cloc-2.00.tar.gz && tar zxvf cloc*.tar.gz -C /opt && rm -rf cloc*.tar.gz && \
    wget https://github.com/jesseduffield/lazygit/releases/download/v0.43.1/lazygit_0.43.1_Linux_x86_64.tar.gz && tar zxvf lazygit*.tar.gz -C /opt && \
    tar zxvf lazygit*.tar.gz && mv lazygit /usr/local/bin && rm LICENSE README.md lazygit*.tar.gz
ENV PATH="/opt/cloc-2.00:$PATH"

# creat work directory, set user to co2024 instead of root and start z-shell when container is up
RUN mkdir /home/co2024/workspace && \
    chown -R 1234:1234 /home/co2024/workspace
USER root
VOLUME /home/co2024/workspace
WORKDIR /home/co2024/workspace

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
