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
	--net=host \
	-v ~/.Xauthority:/home/test/.Xauthority \
	-v /tmp/.X11-unix:/tmp/.X11-unix \
	-v ./workspace:/home/test/workspace \
	co_test
