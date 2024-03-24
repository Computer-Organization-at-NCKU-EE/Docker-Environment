# Use Ubuntu as base image
FROM ubuntu:latest

# Set environment variables
ARG U_NAME

# Set up the user
RUN useradd -ms /bin/zsh $U_NAME

# Install necessary packages
RUN apt-get update && \
  apt-get install -y \
  git \
  sudo \
  curl \
  wget \
  build-essential \
  cmake \
  autoconf \
  automake \
  autotools-dev \
  curl \
  libmpc-dev \
  libmpfr-dev \
  libgmp-dev \
  gawk \
  bison \
  flex \
  texinfo \
  gperf \
  libtool \
  patchutils \
  bc \
  zlib1g-dev \
  libexpat-dev \
  libusb-1.0-0-dev \
  git \
  gtkwave \
  verilator \
  && apt-get clean && rm -rf /var/lib/apt/lists/*

# Create a directory named "workspace" under the home directory of the user
RUN mkdir /home/$U_NAME/workspace && chown -R $U_NAME:$U_NAME /home/$U_NAME/workspace

# Install zsh shell and oh-my-zsh
RUN apt-get update && \
  apt-get install -y zsh && \
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" && \
  chsh -s $(which zsh) $U_NAME

# Set up directory for mounting
VOLUME /home/$U_NAME/workspace

# Set the user for subsequent commands
USER $U_NAME

# Start zsh shell when starting the container
CMD ["/bin/zsh"]
