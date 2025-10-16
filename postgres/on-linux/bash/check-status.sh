#!/bin/bash


## Base paths
BASE_DIR=~/Development

# tree "${BASE_DIR}" -L 3 -d

IFS=$'\n'

local prefix=""

for line in $(tree "${BASE_DIR}" -L 3 -d)
do
    if [[ "$line" =~ ^([├──│]+)Postgres ]]; 
    then
        echo "${line} (fine)"
        prefix=${BASH_REMATCH[1]}
    else
        echo "${line}"
    fi
done 
echo "${prefix}"
# IFS=
# tree "${BASE_DIR}" -L 3 -d | while  read -r line; 
# do
#     echo  "${line}"  # или другая обработка
# done
