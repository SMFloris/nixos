#!/usr/bin/env bash

set -x

host="$(whoami)@$(hostname)"
focusedWindow=$(swaymsg -t get_tree -r | jq -r '.. | select(.type?) | select(.focused==true) | select(.shell=="xdg_shell")')

appId=$(echo "${focusedWindow}" | jq -r '.app_id')
title=$(echo "${focusedWindow}" | jq -r '.name')

if [[ ${appId} == "Thunar" ||  ${appId} == "thunar" ]]; then
  thunarSuffix=" - Thunar"
  wd=${title/"$thunarSuffix"/""}
  if [[ ${wd} != ${title} ]]; then
    exec alacritty --working-directory "${wd/'~'/"$HOME"}"
  fi
fi

if [[ ${title} =~ ^${host}.* ]]; then
  wd=$(echo "$title" | cut -d':' -f2 | xargs)
  wd=${wd/'~'/"$HOME"}
  if [ -d "$wd" ]; then
    exec alacritty --working-directory "$wd"
  elif [[ -d $(basename "$wd") ]]; then
    exec alacritty --working-directory "$(basename "$wd")"
  fi
fi

exec alacritty
