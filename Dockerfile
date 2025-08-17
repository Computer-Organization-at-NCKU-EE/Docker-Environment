# stage: baes-image
FROM ubuntu:24.04 AS base-image
# setup timezone and change apt download source URL
ENV TZ="Asia/Taipei"
RUN apt-get update \
    && apt-get install -y --no-install-recommends tzdata \
    && ln -snf /usr/share/zoneinfo/$TZ /etc/localtime \
    && echo $TZ > /etc/timezone \
    && dpkg-reconfigure -f noninteractive tzdata \
    && sed -i "s/archive.ubuntu.com/mirror.twds.com.tw/g" /etc/apt/sources.list.d/ubuntu.sources

# stage: build-riscv
FROM base-image AS build-riscv
ARG RISCV_GNU_DEP="autoconf automake autotools-dev curl python3 python3-pip \
  libmpc-dev libmpfr-dev libgmp-dev gawk build-essential bison flex texinfo gperf \
  libtool patchutils bc zlib1g-dev libexpat-dev ninja-build git cmake libglib2.0-dev"
RUN apt-get update && apt-get install -y ${RISCV_GNU_DEP}
RUN alias python="python3" \
    && git clone https://github.com/riscv/riscv-gnu-toolchain \
    && cd riscv-gnu-toolchain \
    && ./configure --prefix=/opt/riscv-gnu-toolchain --disable-gdb --disable-multilib --with-arch=rv32i --with-abi=ilp32 \
    && make -j $(nproc)

# stage: build-veriltor
FROM base-image AS build-verilator
ARG VERILATOR_DEP="git help2man perl python3 make autoconf g++ flex bison ccache \
  libgoogle-perftools-dev numactl perl-doc"
RUN apt-get update && apt-get install -y ${VERILATOR_DEP} \
    && git clone https://github.com/verilator/verilator /opt/_verilator \
    && cd /opt/_verilator \
    && git checkout stable \
    && autoconf \
    && ./configure --prefix=/opt/verilator \
    && make -j $(nproc) \
    && make install

# stage: final
FROM base-image AS final
ARG BASIC="fish sudo git vim build-essential curl wget tar unzip make cmake ccache help2man \
  gtkwave libreadline-dev x11-utils x11-apps man-db python3 python3-pip perl perl-doc \
  clangd clang-format software-properties-common valgrind unminimize feh sxiv numactl"
ARG RUST_PLOTTERS_DEP="pkg-config libfreetype6-dev libfontconfig1-dev"
RUN apt-get update && apt-get install -y ${BASIC} \
    && yes | unminimize \
    && apt-add-repository ppa:maveonair/helix-editor && apt-get update && apt-get install -y helix \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# copy riscv-gnu-toolchain, verilator and sail into final stage image
COPY --from=build-riscv /opt/riscv-gnu-toolchain /opt/riscv-gnu-toolchain
COPY --from=build-verilator /opt/verilator /opt/verilator

# install verible and svls systemverilog LSP
RUN wget https://github.com/chipsalliance/verible/releases/download/v0.0-4013-gba3dc371/verible-v0.0-4013-gba3dc371-linux-static-x86_64.tar.gz \
    && tar zxvf verible-v0.0-4013-gba3dc371-linux-static-x86_64.tar.gz \
    && mv verible-v0.0-4013-gba3dc371 /opt/verible && chmod 755 --recursive /opt/verible \
    && rm -rf verible-v0.0-4013-gba3dc371-linux-static-x86_64.tar.gz \
    # svls LSP
    && wget https://github.com/dalance/svls/releases/download/v0.2.12/svls-v0.2.12-x86_64-lnx.zip \
    && unzip svls-v0.2.12-x86_64-lnx.zip && mv svls /usr/local/bin \
    && rm -rf svls-v0.2.12-x86_64-lnx.zip

# install zellij (like tmux)
RUN wget https://github.com/zellij-org/zellij/releases/download/v0.40.1/zellij-x86_64-unknown-linux-musl.tar.gz && \
    tar xvf zellij*.tar.gz && mv zellij /usr/local/bin && \
    rm zellij*.tar.gz

# setup binary search PATH
ENV PATH="/opt/riscv-gnu-toolchain/bin:$PATH"
ENV PATH="/opt/verilator/bin:$PATH"
ENV PATH="/opt/verible/bin:$PATH"

# install useful tools for command-line
RUN apt-get update && apt-get install -y fzf bat fd-find silversearcher-ag \
    && apt-get clean && apt-get autoclean && rm -rf /var/lib/apt/lists/* \
    && wget https://github.com/AlDanial/cloc/releases/download/v2.06/cloc-2.06.tar.gz \
    && tar zxvf cloc*.tar.gz -C /opt && rm -rf cloc*.tar.gz \
    && wget https://github.com/jesseduffield/lazygit/releases/download/v0.43.1/lazygit_0.43.1_linux_x86_64.tar.gz \
    && tar zxvf lazygit*.tar.gz -C /opt \
    && tar zxvf lazygit*.tar.gz && mv lazygit /usr/local/bin && cd /opt && rm lazygit*
ENV PATH="/opt/cloc-2.06:$PATH"

# Install Bluespec System Verilog Compiler (bsc)
RUN wget https://github.com/B-Lang-org/bsc/releases/download/2025.01.1/bsc-2025.01.1-ubuntu-24.04.tar.gz; \
    mkdir /opt/bluespec; \
    tar zxvf bsc-2025.01.1-ubuntu-24.04.tar.gz -C /opt/bluespec --strip-components=1; \
    rm bsc-2025.01.1-ubuntu-24.04.tar.gz
ENV PATH=/opt/bluespec/bin:$PATH

# change password of built-in ubuntu user
RUN echo "ubuntu:1234" | chpasswd

# create "workspace" directory
RUN mkdir /home/ubuntu/workspace \
    && chown -R ubuntu:ubuntu /home/ubuntu/workspace \
    && mkdir -p /home/ubuntu/.config
COPY ./config/helix/ /home/ubuntu/.config/helix/
RUN chown -R ubuntu:ubuntu /home/ubuntu/.config

# mark /home/ubuntu/workspace as mount point
VOLUME /home/ubuntu/workspace

# specify work-dir and user
USER ubuntu
WORKDIR /home/ubuntu/workspace

# Install Rust Toolchain via rustup (includes rust-analyzer as LSP)
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y; \
    . "$HOME/.cargo/env"; \
    source "$HOME/.cargo/env.fish"; \
    rustup target add riscv32im-unknown-none-elf; \
    rustup component add llvm-tools; \
    cargo install cargo-binutils; \
    rustup component add rust-analyzer

# Install pre-commit framework for Git pre-commit hooks
RUN pip install --user --break-system-package pre-commit
ENV PATH=/home/ubuntu/.local/bin:$PATH

# set container's entrypoint as a infinite process
ENTRYPOINT [ "sleep", "infinity" ]
