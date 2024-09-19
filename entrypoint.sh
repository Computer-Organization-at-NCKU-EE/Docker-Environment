#!/bin/bash

# Change UID and GID for the co2024 user
if [ -n "$HOST_UID" ] && [ -n "$HOST_GID" ]; then
    # Update the group ID
    groupmod -g "$HOST_GID" co2024
    # Update the user ID
    usermod -u "$HOST_UID" co2024
    # Change ownership of the home directory
    chown -R co2024:co2024 /home/co2024
fi

# Switch to the default user
su -s /usr/bin/zsh co2024
