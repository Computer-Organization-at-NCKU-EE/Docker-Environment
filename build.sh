#!/usr/bin/bash

# Build the Docker image passing the username as argument
mkdir workspace
docker build --build-arg USERNAME=$(whoami) \
	--build-arg UID=$(id -u) \
	--build-arg GID=$(id -g) \
	-t co_test .

# Check if the Docker build was successful
if [ $? -eq 0 ]; then
	echo "Docker image built successfully."
else
	echo "Error: Docker build failed."
fi
