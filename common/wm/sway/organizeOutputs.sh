#!/usr/bin/env bash

source "$(dirname "$0")/workspaces.sh"

for index in "${!outputs[@]}"; do
  for ((slot = 1; slot <= 10; slot++)); do
    name=$((index * 10 + slot))
    swaymsg "workspace \"$name\" output ${outputs[index]} eDP-1"
  done
done
