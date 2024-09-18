#!/usr/bin/bash

# Prompt the user for the desired username
# read -p "Enter the desired username: " U_NAME
# # Check if the username is provided
# if [ -z "$U_NAME" ]; then
# 	echo "Error: Username cannot be empty."
# 	exit 1
# fi
# run container
docker run -it -e DISPLAY=$DISPLAY \
    --rm=true \
    --net=host \
    -v ~/.gitconfig:/home/co2024/.gitconfig \
    -v ~/.ssh:/home/co2024/.ssh \
    -v ~/.Xauthority:/home/co2024/.Xauthority \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    -v co2024_volume:/home/co2024/workspace \
    -v ./zshrc.zsh-example:/home/co2024/.zshrc \
    -v ./config:/home/co2024/.config \
    registry.course.aislab.ee.ncku.edu.tw/113-1/docker-env/co2024-docker:latest
