#!/bin/bash

# Check if an argument is provided
if [ -z "$1" ] || [ $# -ne 1 ]; then
    echo "Usage: $0 <container_name>"
    exit 1
fi

# Assign the argument to a variable
# Use the date of building time as the image tag
CONTAINER_NAME_PREFIX="$1"
CONTAINER_NAME=${CONTAINER_NAME_PREFIX}-dev-container
# IMAGE_NAME=haouo/${CONTAINER_NAME_PREFIX}-dev-image:$(date +"%Y%m%d")
IMAGE_NAME=ghcr.io/computer-organization-at-ncku-ee/co-docker-env:latest


# check if the image exists, and create it if not
if ! docker image inspect "$IMAGE_NAME" >/dev/null 2>&1; then
    echo "Docker image '$IMAGE_NAME' not found. Building..."

    # Ensure a Dockerfile exists before building
    if [ ! -f "./Dockerfile" ]; then
        echo "Error: No Dockerfile found in the current directory."
        exit 1
    fi

    docker build --platform linux/amd64 -t "$IMAGE_NAME" .
    if [ $? -ne 0 ]; then
        echo "Error: Failed to build the Docker image."
        exit 1
    fi
fi

# create docker volume
VOLUME_NAME="${CONTAINER_NAME_PREFIX}-workspace-volume"
if ! docker volume inspect "$VOLUME_NAME" > /dev/null 2>&1; then
    echo "Creating docker volume..."
    docker volume create ${CONTAINER_NAME_PREFIX}-workspace-volume
else
    echo "Volume $VOLUME_NAME already exists."
fi

# create "attach.sh" script for attaching to detached container
cat << EOF > attach.sh
xhost +
if docker ps --filter "name=${CONTAINER_NAME}" --filter "status=running" | grep -G "${CONTAINER_NAME}" >> /dev/null; then
    docker exec -it ${CONTAINER_NAME_PREFIX}-dev-container /usr/bin/fish
elif docker ps -a --filter "name=${CONTAINER_NAME}" --filter "status=exited" | grep -G "${CONTAINER_NAME}" >> /dev/null; then
    docker start ${CONTAINER_NAME}; docker exec -it ${CONTAINER_NAME} /usr/bin/fish
else
    docker run -d --net=host \\
        --platform=linux/amd64 \\
        --env=DISPLAY=host.docker.internal:0 \\
        --volume=/tmp/.X11-unix:/tmp/.X11-unix:rw \\
        --volume=${VOLUME_NAME}:/home/ubuntu/workspace:rw \\
        --name ${CONTAINER_NAME} \\
        ${IMAGE_NAME}
    docker exec -it ${CONTAINER_NAME} /usr/bin/fish
fi
EOF
chmod +x attach.sh
