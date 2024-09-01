#!/usr/bin/bash

# Name of the Docker volume
VOLUME_NAME="co2024_docker"

# Check if the volume exists
if docker volume ls --format '{{.Name}}' | grep -q "^${VOLUME_NAME}$"; then
    echo "Docker volume '${VOLUME_NAME}' already exists."
else
    echo "Docker volume '${VOLUME_NAME}' does not exist. Creating it..."
    docker volume create ${VOLUME_NAME}

    # Check if the volume was successfully created
    if [ $? -eq 0 ]; then
        echo "Docker volume '${VOLUME_NAME}' created successfully."
    else
        echo "Failed to create Docker volume '${VOLUME_NAME}'."
        exit 1
    fi
fi

# build the image
docker build -t co2024_docker .

# Check if the Docker build was successful
if [ $? -eq 0 ]; then
	echo "Docker image built successfully."
else
	echo "Error: Docker build failed."
fi
