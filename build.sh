#!/usr/bin/bash

# build the image
docker build -t registry.course.aislab.ee.ncku.edu.tw/113-1/docker-env/co2024-docker .

# Check if the Docker build was successful
if [ $? -eq 0 ]; then
	echo "Docker image built successfully."
else
	echo "Error: Docker build failed."
fi
