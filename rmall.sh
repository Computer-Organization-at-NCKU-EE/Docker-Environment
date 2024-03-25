#!/usr/bin/bash

docker ps -a | grep co_test | cut -d ' ' -f 1 | xargs docker rm
