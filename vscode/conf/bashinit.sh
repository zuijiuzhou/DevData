#!/bin/bash
source ~/.bashrc

ros2_root=/opt/ros/jazzy
moveit2_root=$HOME/moveit2/moveit2/install
scene_root=$HOME/view_planner_pro/scene_manage_ws/install

# export LD_LIBRARY_PATH=\
# $ros2_root/lib:\
# $moveit2_root/moveit_core/lib:\
# $moveit2_root/moveit_ros_planning/lib:\
# $moveit2_root/moveit_ros_visualization/lib:\
# $moveit2_root/moveit_ros_planning_interface/lib:\
# ${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}

source $ros2_root/setup.bash
source $scene_root/setup.bash
source $moveit2_root/setup.bash

echo "Environment initialized."