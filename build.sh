#!/usr/bin/bash

# Prompt the user for the desired username
read -p "Enter the desired username: " U_NAME

# Check if the username is provided
if [ -z "$U_NAME" ]; then
	echo "Error: Username cannot be empty."
	exit 1
fi

# Build the Docker image passing the username as argument
mkdir workspace
docker build --build-arg U_NAME="$U_NAME" --build-arg UID=$(id -u) -t co_test .

# Check if the Docker build was successful
if [ $? -eq 0 ]; then
	echo "Docker image built successfully."
else
	echo "Error: Docker build failed."
fi
