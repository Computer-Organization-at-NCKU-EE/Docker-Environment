#!/bin/bash
# Please change line 1 to `!/bin/bash` if you are using MacOS

# Prompt the user for the desired username
# read -p "Enter the desired username: " U_NAME
# # Check if the username is provided
# if [ -z "$U_NAME" ]; then
# 	echo "Error: Username cannot be empty."
# 	exit 1
# fi
# run container
sudo docker run -it -e DISPLAY=docker.for.mac.host.internal:0\
    --rm=true\
    --net=host\
    --platform linux/amd64\
    -e HOST_UID=$(id -u) -e HOST_GID=$(id -g)\
    -v ~/.ssh:/home/co2024/.ssh\
    -v ~/.gitconfig:/home/co2024/.gitconfig\
    -v /tmp/.X11-unix:/tmp/.X11-unix:ro\
    -v ./workspace:/home/co2024/workspace\
    -v ./zshrc.zsh-example:/home/co2024/.zshrc\
    -v ./config:/home/co2024/.config\
    registry.course.aislab.ee.ncku.edu.tw/113-1/docker-env/co2024-docker:latest
