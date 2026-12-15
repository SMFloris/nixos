"""Open a new tiled Alacritty or toggle a floating one per starting directory."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import subprocess
import time

RUNTIME = Path(os.environ["XDG_RUNTIME_DIR"])
PREFIX = "AlacrittyContext-"


def query(*args):
    try:
        return subprocess.check_output(args, text=True, timeout=0.6,
                                       stderr=subprocess.DEVNULL).rstrip("\n")
    except (OSError, subprocess.SubprocessError):
        return ""


def terminal_directory(pid):
    # The foreground process group belongs to the interactive job, not to
    # Codex's background tools or Neovim's language servers.
    children = {}
    groups = {}
    for line in query("ps", "-u", str(os.getuid()), "-o", "pid=,ppid=,tpgid=,comm=").splitlines():
        child, parent, group, name = line.split(None, 3)
        children.setdefault(int(parent), []).append(int(child))
        groups[int(child)] = (int(group), name)
    for child in children.get(pid, []):
        foreground = groups[child][0]
        if foreground not in groups:
            continue
        if groups[foreground][1] == "nvim":
            # Neovim can use a separate cwd per tab or window (:tcd / :lcd).
            for editor in [foreground, *children.get(foreground, [])]:
                for sock in RUNTIME.glob(f"nvim.{editor}.*"):
                    cwd = query("nvim", "--server", str(sock), "--remote-expr", "getcwd()")
                    if cwd and Path(cwd).is_dir():
                        return Path(cwd)
        for process in (foreground, child):
            try:
                return Path(f"/proc/{process}/cwd").resolve(strict=True)
            except OSError:
                continue
    return Path.home()


def directory(window):
    app = window.get("app_id") or ""
    if app == "dev.duxlabs.files":
        path = query("qs", "ipc", "--pid", str(window["pid"]), "call",
                     "terminalContext", "directory")
        if path.startswith("/") and Path(path).is_dir():
            return Path(path).resolve()
    elif app.lower() == "thunar":
        title = window.get("name") or ""
        if title.endswith(" - Thunar"):
            path = Path(title.removesuffix(" - Thunar")).expanduser()
            if path.is_absolute() and path.is_dir():
                return path
    elif window.get("pid"):
        if app.lower() in ("alacritty", "foot", "kitty", "wezterm", "com.mitchellh.ghostty") or (
            query("cat", f"/proc/{window['pid']}/comm") == "alacritty"
        ):
            return terminal_directory(window["pid"])
    return Path.home()


def nodes(node, workspace=None):
    if node["type"] == "workspace":
        workspace = node["name"]
    yield workspace, node
    for child in node["nodes"] + node["floating_nodes"]:
        yield from nodes(child, workspace)


def tree():
    return list(nodes(json.loads(subprocess.check_output(["swaymsg", "-rt", "get_tree"]))))


def command(window, action):
    subprocess.run(["swaymsg", "-q", f"[con_id={window['id']}] {action}"], check=True)


def toggle(windows, current, focused):
    if (focused.get("app_id") or "").startswith(PREFIX):
        command(focused, "move scratchpad")
        return

    cwd = directory(focused)
    app = PREFIX + hashlib.sha256(os.fsencode(cwd)).hexdigest()[:20]
    target = None
    for ws, window in windows:
        if window.get("app_id") == app:
            target = ws, window
        elif ws == current and (window.get("app_id") or "").startswith(PREFIX):
            command(window, "move scratchpad")

    if target:
        ws, window = target
        if ws == current:
            command(window, "move scratchpad")
        else:
            if ws != "__i3_scratch":
                command(window, "move scratchpad")
            command(window, "scratchpad show, move position center, focus")
        return

    # Pass the path as an argument, even when it contains quotes or spaces.
    proc = subprocess.Popen(["alacritty", "--class", app, "--working-directory", str(cwd)])
    for _ in range(50):
        time.sleep(0.06)
        if proc.poll() is not None or any(w.get("app_id") == app for _, w in tree()):
            break


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tiled", action="store_true", help="Always open a new terminal")
    args = parser.parse_args()
    windows = tree()
    current, focused = next((ws, w) for ws, w in windows if w["focused"])
    if args.tiled:
        os.execlp("alacritty", "alacritty", "--working-directory", str(directory(focused)))

    with (RUNTIME / "context-terminal.lock").open("w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise SystemExit
        toggle(windows, current, focused)
