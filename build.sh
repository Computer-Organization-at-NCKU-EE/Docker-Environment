#!/usr/bin/bash

# Build the Docker image passing the username as argument
mkdir -p workspace
docker build -t co2024_docker .

# Check if the Docker build was successful
if [ $? -eq 0 ]; then
	echo "Docker image built successfully."
else
	echo "Error: Docker build failed."
fi
