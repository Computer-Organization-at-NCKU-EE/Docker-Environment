# stage: baes-image
FROM ubuntu:24.04 as baes-image
# setup timezone and change apt download source URL
ENV TZ="Asia/Taipei"
RUN apt-get update \
    && apt-get install --no-install-recommends tzdata \
    && ln -snf /usr/share/zoneinfo/$TZ /etc/localtime \
    && echo $TZ > /etc/timezone \
    && dpkg-reconfigure -f noninteractive tzdata \
    && sed -i "s/archive.ubuntu.com/mirror.twds.com.tw/g" /etc/apt/sources.list.d/ubuntu.sources

# stage: build-riscv
FROM base-image as build-riscv
ARG RISCV_GNU_DEP="autoconf automake autotools-dev curl python3 python3-pip \
  libmpc-dev libmpfr-dev libgmp-dev gawk build-essential bison flex texinfo gperf \
  libtool patchutils bc zlib1g-dev libexpat-dev ninja-build git cmake libglib2.0-dev"
RUN apt-get update && apt-get install ${RISCV_GNU_DEP}
RUN alias python="python3" \
    && git clone https://github.com/riscv/riscv-gnu-toolchain \
    && cd riscv-gnu-toolchain \
    && ./configure --prefix=/opt/riscv-gnu-toolchain --disable-gdb --disable-multilib --with-arch=rv32im --with-abi=ilp32 \
    && make -j $(nproc)

# stage: build-veriltor
FROM base-image as build-verilator
ARG VERILATOR_DEP="git help2man perl python3 make autoconf g++ flex bison ccache \
  libgoogle-perftools-dev numactl perl-doc"
RUN apt-get update && apt-get install ${VERILATOR_DEP} \
    && git clone https://github.com/verilator/verilator /opt/_verilator \
    && cd /opt/_verilator \
    && git checkout stable \
    && autoconf \
    && ./configure --prefix=/opt/verilator \
    && make -j $(nproc) && \
    && make install

# stage: build-sail
FROM base-image as build-sail
ARG SAIL_DEP="opam build-essential libgmp-dev z3 pkg-config"
RUN apt-get update && apt-get install ${SAIL_DEP} \
    && opam init --disable-sandboxing \
    && opam switch create 5.1.0 \
    && eval $(opam config env) && eval $(opam env) \
    && opam install -y sail

# stage: final
FROM base-image as final
ARG BASIC="fish sudo git vim build-essential curl wget tar unzip make \
  gtkwave libreadline-dev x11-utils x11-apps man-db python3 python3-pip \
  clangd clang-format software-properties-common valgrind unminimize feh sxiv"
ARG RUST_PLOTTERS_DEP="pkg-config libfreetype6-dev libfontconfig1-dev"
RUN apt-get update && apt-get install -y ${BASIC} \
    && yes | unminimize \
    && apt-add-repository ppa:maveonair/helix-editor && apt-get update && apt-get install -y helix \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# install verible and veridian lsp for systemverilog
RUN wget https://github.com/chipsalliance/verible/releases/download/v0.0-4005-gfb69b42d/verible-v0.0-4005-gfb69b42d-linux-static-x86_64.tar.gz && \
    tar zxvf verible-v0.0-4005-gfb69b42d-linux-static-x86_64.tar.gz && \
    mv verible-v0.0-4005-gfb69b42d /opt/verible && chmod 755 --recursive /opt/verible && rm -rf verible-v0.0-4005-gfb69b42d-linux-static-x86_64.tar.gz
    # wget https://github.com/vivekmalneedi/veridian/releases/download/nightly/veridian-ubuntu-22.04.tar.gz && \
    # tar zxvf veridian-ubuntu-22.04.tar.gz && \
    # mv veridian /usr/local/bin && rm veridian-ubuntu-22.04.tar.gz

# install zellij (like tmux)
RUN wget https://github.com/zellij-org/zellij/releases/download/v0.40.1/zellij-x86_64-unknown-linux-musl.tar.gz && \
    tar xvf zellij*.tar.gz && mv zellij /usr/local/bin && \
    rm zellij*.tar.gz

# setup binary search PATH
ENV PATH="/opt/riscv-gnu-toolchain/bin:$PATH"
ENV PATH="/opt/verilator/bin:$PATH"
ENV PATH="/opt/verible/bin:$PATH"

# install useful tools for command-line
RUN apt-get update && apt-get install -y fzf bat fd-find silversearcher-ag && apt-get clean && apt-get autoclean && \
    wget https://github.com/AlDanial/cloc/releases/download/v2.04/cloc-2.04.tar.gz && tar zxvf cloc*.tar.gz -C /opt && rm -rf cloc*.tar.gz && \
    wget https://github.com/jesseduffield/lazygit/releases/download/v0.43.1/lazygit_0.43.1_linux_x86_64.tar.gz && tar zxvf lazygit*.tar.gz -C /opt && \
    tar zxvf lazygit*.tar.gz && mv lazygit /usr/local/bin && cd /opt && rm lazygit*
ENV PATH="/opt/cloc-2.00:$PATH"

# Install Bluespec System Verilog Compiler (bsc)
RUN wget https://github.com/B-Lang-org/bsc/releases/download/2025.01.1/bsc-2025.01.1-ubuntu-24.04.tar.gz; \
    mkdir /opt/bluespec; \
    tar zxvf bsc-2025.01.1-ubuntu-24.04.tar.gz -C /opt/bluespec --strip-components=1; \
    rm bsc-2025.01.1-ubuntu-24.04.tar.gz
ENV PATH=/opt/bluespec/bin:$PATH

# change password of built-in ubuntu user
RUN echo "ubuntu:1234" | chpasswd

# create "workspace" directory
RUN mkdir /home/ubuntu/workspace && \
    chown -R ubuntu:ubuntu /home/ubuntu/workspace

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

# Isntall "Sail" ISA specification language
RUN     
ENV PATH=/home/ubuntu/.opam/5.1.0/bin:$PATH

# Install pre-commit framework for Git pre-commit hooks
RUN pip install --user --break-system-package pre-commit
ENV PATH=/home/ubuntu/.local/bin:$PATH

# set container's entrypoint as a infinite process
ENTRYPOINT ["tail"]
CMD ["-f","/dev/null"]
