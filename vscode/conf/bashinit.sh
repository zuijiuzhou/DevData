#!/bin/bash

set +x

# 加载 /etc/profile.d/ 下的所有脚本
if [ -d /etc/profile.d ]; then
    for script in /etc/profile.d/*.sh; do
        if [ -f "$script" ]; then
            . "$script"
        fi
    done
fi


# 加载~/.bashrc
source ~/.bashrc

# 当前工程目录
export IPLAN_PROJ_DIR="$(dirname "$(dirname "${BASH_SOURCE[0]}")")"
# ROS根目录
export IPLAN_ROS2_ROOT=/opt/ros/jazzy
# 生产环境ROS根目录，只有必要的包
export IPLAN_ROS2_ROOT_FOR_PACKING=/opt/ros/jazzy_prod
# MOVEIT2根目录，包含install
export IPLAN_MOVEIT2_ROOT=$HOME/iPlan/moveit2/install
# 场景资源根目录，包含install
export IPLAN_SCENE_ROOT=$HOME/iPlan/scene/install_std
# 工程安装目录
export IPLAN_INSTALL_DIR=$IPLAN_PROJ_DIR/install
# 工程发布编译目录
export IPLAN_BUILD_DIR_REL=$IPLAN_PROJ_DIR/build/Release
# ROS域ID
export ROS_DOMAIN_ID=99
export ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST

unset DEBUGINFOD_URLS

source $IPLAN_ROS2_ROOT/setup.bash
source $IPLAN_SCENE_ROOT/setup.bash
source $IPLAN_MOVEIT2_ROOT/setup.bash

# 保证本程序的lib文件夹优先
export LD_LIBRARY_PATH=\
$IPLAN_INSTALL_DIR/lib\
${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}

echo "Environment initialized."