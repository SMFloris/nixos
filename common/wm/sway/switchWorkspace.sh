#!/usr/bin/env bash

focusedOutput=$(swaymsg -t get_workspaces -r | jq -er '.[] | select(.focused) | .output') || exit 1
workspace=$1
source "$(dirname "$0")/workspaces.sh"

for index in "${!outputs[@]}"; do
  if [[ "$focusedOutput" == "${outputs[index]}" ]]; then
    workspace=$((workspace + index * 10))
    break
  fi
done

if [[ "${2:-}" == "move" ]]; then
  exec swaymsg "move container to workspace number $workspace"
fi

exec swaymsg "workspace number $workspace"
