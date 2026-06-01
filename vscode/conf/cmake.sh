#!/bin/bash

init_env(){
    local SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
    source $SCRIPT_DIR/bashinit.sh > /dev/null 2>&1
}

init_env

# 使用 $@ 来传递所有参数给 cmake
cmake "$@"