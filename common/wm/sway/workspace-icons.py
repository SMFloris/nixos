"""Label numbered DMS workspace buttons with the apps on them, including floating windows."""
import json
import os
from pathlib import Path
import re

import i3ipc

# First matching rule wins across the whole workspace, independent of focus.
RULES = [
    ("", r"slack|thunderbird|evolution|geary"),
    ("", r"teams-for-linux|discord|halloy|signal|telegram|element-desktop"),
    ("", r"firefox|chromium|google-chrome|brave|librewolf|zen-browser"),
    ("", r"^steam$|steamwebhelper"),
    ("", r"steam_app_|faugus|gamescope|protontricks|battle\.net|wine|godot"),
    ("", r"nvim|neovim|gvim|jetbrains|vscodium|^code$"),
    ("", r"alacritty|foot|kitty|wezterm|ghostty|konsole|xterm"),
    ("", r"qbittorrent|transmission|deluge"),
    ("", r"duxlabs\.files|thunar|nautilus|dolphin|pcmanfm"),
    ("", r"spotify"),
    ("", r"vlc|mpv|obsproject|^obs$"),
    ("", r"mongodb|mysql|dbeaver|datagrip|pgadmin"),
    ("", r"bruno|insomnia|yaak|postman"),
    ("", r"virt-manager|virt-viewer|remote-viewer|remmina|vncviewer"),
    ("", r"kicad|pcbnew|eeschema|vial|kyrialayer"),
    ("", r"blender|gimp|inkscape|krita|deepnest"),
    ("", r"ristretto|loupe|gwenview"),
    ("", r"calendar|khal"),
    ("", r"libreoffice|soffice|xournal|notepad|marktext|evince|okular"),
    ("", r"settings|control-center|pavucontrol|blueman"),
]
OTHER = ""  # window


def app_id(window):
    return window.app_id or window.window_class or window.window_instance or ""


def dominant_icon(workspace):
    apps = [app_id(w).lower() for w in workspace if w.pid or w.window]
    for icon, pattern in RULES:
        if any(re.search(pattern, app) for app in apps):
            return icon
    return OTHER if apps else None


# Only publish occupied slots. Renaming Sway workspaces leaves stale entries in DMS.
state = Path(os.environ["XDG_RUNTIME_DIR"]) / "sway-workspace-icons.json"


def refresh(ipc, event=None):
    labels = {}
    tree = ipc.get_tree()
    for workspace in tree.workspaces():
        if workspace.num > 0 and workspace.name == str(workspace.num):
            icon = dominant_icon(workspace)
            if icon:
                labels[workspace.name] = icon

    # Sway's floating scratchpad windows are omitted by i3ipc's leaves().
    scratch = tree.scratchpad()
    labels["scratchpad"] = [
        {"id": w.id, "app": app_id(w), "fallback": dominant_icon([w])}
        for w in scratch if w.pid or w.window
    ] if scratch else []
    data = json.dumps(labels)
    if not state.exists() or state.read_text() != data:
        tmp = state.with_suffix(".tmp")
        tmp.write_text(data)
        tmp.replace(state)


if __name__ == "__main__":
    ipc = i3ipc.Connection(socket_path=os.environ["SWAYSOCK"])
    for event in ("window::new", "window::close", "window::move", "window::floating",
                  "workspace::init", "workspace::empty", "workspace::move",
                  "workspace::rename", "workspace::reload"):
        ipc.on(event, refresh)
    refresh(ipc)
    ipc.main()
