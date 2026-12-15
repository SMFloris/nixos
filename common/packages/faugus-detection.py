"""Identify a selected game without running it. Only titles and app IDs go to Steam."""
from datetime import datetime, timezone
import os
from pathlib import Path
import re
import sys

from gi.repository import Gdk, GLib, GObject, Gtk
from faugus import steam_art
from faugus.utils import extract_exe_title, format_title, idle_add_while_open, run_in_background


def local_id(folder):
    for name in ("steam_appid.txt", "steam_settings/steam_appid.txt",
                 "steam_api.ini", "steam_emu.ini"):
        path = folder / name
        if not path.is_file() or path.is_symlink():
            continue
        try:
            with path.open("rb") as stream:
                text = stream.read(65536).decode("utf-8-sig", "ignore")
        except OSError:
            continue
        pattern = r"(?im)^\s*appid\s*=\s*(\d+)\s*$" if name.endswith(".ini") else r"^\s*(\d+)\s*$"
        match = re.search(pattern, text)
        if match and len(match[1]) <= 9 and int(match[1]) not in (0, 480):
            return int(match[1])


def key(title):
    return re.sub(r"[\W_]", "", title.casefold().replace("&", "and"))


def clean(text):
    text = re.sub(r"(?i)\s*[\[(](?:fitgirl|dodi|repack|gog|multi\d+|v\d).*?$", "", text)
    text = re.sub(r"(?i)[ ._-]+(?:v\d+(?:\.\d+)*|build[ _-]*\d+|repack|setup|installer|win64-shipping)\b.*$", "", text)
    text = re.sub(r"(?i)^(setup|install)[ _.-]+", "", text)
    text = re.sub(r"[_\s]+", " ", text).strip(" .-")
    if len(text) > 160 or "/" in text or "\\" in text:
        return ""
    if re.fullmatch(r"(?:setup|install|installer|game|launcher|start|update|unins|"
                    r"bootstrappackagedgame|unityplayer|unrealengine|innosetup|"
                    r"smartsteamloader|applications?|programfiles|games|downloads?|"
                    r"desktop|drivec|bin|binaries|windows|win|x|data|temp|tmp|home|"
                    r"users?|documents|faugus|torrents?)(?:x?\d+)?", key(text)):
        return ""
    return text if key(text) else ""


def find_new_executable(prefix, title, started):
    """Only accept one newly created, title-matching game binary in this prefix."""
    root = Path(prefix) / "drive_c"
    if root.is_symlink() or not key(title):
        return None
    match = None
    for folder, dirs, names in os.walk(root):
        dirs[:] = [d for d in dirs if d.casefold() not in {
            "windows", "users", "programdata", "common files", "_redist", "redist"}]
        for name in names:
            if not name.lower().endswith(".exe"):
                continue
            path = Path(folder, name)
            stem = key(clean(path.stem))
            if not stem or (stem != key(title) and not (
                    len(stem) >= 4 and key(title).startswith(stem) and key(path.parent.name) == key(title))):
                continue
            try:
                if path.is_symlink() or not path.is_file() or path.stat().st_ctime < started:
                    continue
            except OSError:
                continue
            if match:
                return None
            match = str(path)
    return match


def identify(path):
    path = Path(path)
    title = clean(extract_exe_title(str(path)))
    if not title and path.parent != Path.home():
        title = clean(path.parent.name)
    if not title:
        title = clean(re.sub(r"(?<=[a-z])(?=[A-Z])", " ", path.stem))
    return title, local_id(path.parent)


def resolve(title, appid):
    if appid:
        items = steam_art.details([appid])
        if items:
            return items, True
    if not title:
        return [], False
    results = steam_art.search(title)
    exact = [i for i, name in results.items() if key(name) == key(title)]
    ids = exact or list(results)
    items = steam_art.details(ids[:5]) if ids else []
    return items, len(exact) == 1


class Detection:
    def __init__(self, dialog):
        self.dialog = dialog
        self.row = Gtk.Box(spacing=6)
        self.menu = Gtk.MenuButton(hexpand=True)
        self.run = Gtk.Button(label="Run installer")
        self.run.connect("clicked", self.start)
        self.row.append(self.menu)
        self.row.append(self.run)
        dialog.grid_title.attach(self.row, 0, 2, 4, 1)
        self.reset()
        dialog.entry_title.connect("changed", self.edited)

    def reset(self):
        self.token = object()
        self.installer = None
        self.auto = ""
        self.appid = ""
        self.row.set_visible(False)
        self.menu.set_popover(None)

    def edited(self, entry):
        if self.dialog._suggestion_programmatic:
            return
        installer = self.installer
        self.reset()
        if installer:
            self.installer = installer
            self.row.set_visible(True)
            self.menu.set_visible(False)
            self.run.set_sensitive(bool(format_title(entry.get_text())))

    def start(self, button):
        if self.installer and self.dialog.validate_fields(entry="prefix"):
            path, self.installer = self.installer, None
            self.token = object()
            self.row.set_visible(False)
            self.dialog.run_selected_installer(path)

    def select(self, path, installer=False, installed=False):
        dialog = self.dialog
        current = dialog.entry_title.get_text().strip()
        if not installer and self.installer and current != self.auto:
            self.reset()
        if current and current != self.auto:
            if installer:
                self.installer = path
                self.start(None)
            return
        if installed and self.appid:
            return
        self.reset()
        token = self.token
        self.installer = path if installer else None
        self.row.set_visible(True)
        self.run.set_visible(installer)
        self.run.set_sensitive(False)
        self.menu.set_visible(True)
        self.menu.set_sensitive(False)
        self.menu.set_label("Identifying game…")
        if not installed and current:
            self.apply("", "", False)

        def work():
            try:
                title, appid = identify(path)
            except OSError:
                title, appid = "", None
            if installed:
                title = current or title
            items, unique = [], False
            try:
                items, unique = resolve(title, appid)
            except Exception as error:
                print(f"Steam title lookup: {error}", file=sys.stderr)
            idle_add_while_open(dialog.closed_event, self.show, token, title, items, unique, installed)

        run_in_background(work)

    def show(self, token, title, items, unique, installed):
        if token is not self.token:
            return
        choices = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        popover = Gtk.Popover(child=choices)
        self.menu.set_popover(popover)
        self.menu.set_sensitive(bool(items))
        self.menu.set_label("Choose Steam match" if items else "No Steam match")
        previews = []
        for item in items:
            stamp = item.get("release", {}).get("steam_release_date")
            year = datetime.fromtimestamp(stamp, timezone.utc).year if stamp else "TBA"
            box = Gtk.Box(spacing=8)
            image = Gtk.Image(pixel_size=48)
            box.append(image)
            label = Gtk.Label(label=f'{item["name"]} ({year})', max_width_chars=32, wrap=True)
            box.append(label)
            button = Gtk.Button(child=box)
            button.connect("clicked", lambda _, i=item, b=box: self.choose(i, b, installed))
            choices.append(button)
            previews.append((item, image, box))

        if unique and len(items) == 1:
            self.choose(items[0], previews[0][2], installed)
        else:
            self.apply(title, "", installed)
            if items:
                self.menu.popup()

        def load():
            for item, image, _ in previews:
                if self.token is not token or self.dialog.closed_event.is_set():
                    return
                assets = item.get("assets", {})
                path = assets.get("library_capsule") or assets.get("header")
                try:
                    data = steam_art.asset(item["id"], path)
                    texture = Gdk.Texture.new_from_bytes(GLib.Bytes.new(data))
                    idle_add_while_open(self.dialog.closed_event, image.set_from_paintable, texture)
                except (OSError, ValueError, GLib.Error):
                    continue

        run_in_background(load)

    def choose(self, item, box, installed):
        self.menu.popdown()
        # Share the chosen thumbnail with the collapsed selector.
        image = box.get_first_child()
        preview = Gtk.Image(pixel_size=48)
        image.bind_property("paintable", preview, "paintable", GObject.BindingFlags.SYNC_CREATE)
        selected = Gtk.Box(spacing=8)
        selected.append(preview)
        selected.append(Gtk.Label(label=f'Steam · {item["id"]}'))
        self.menu.set_child(selected)
        self.apply(item["name"], str(item["id"]), installed)

    def apply(self, title, appid, installed):
        dialog = self.dialog
        prefix = dialog.entry_prefix.get_text()
        default = f"{dialog.default_prefix}/{format_title(dialog.entry_title.get_text())}"
        self.auto, self.appid = title, appid
        dialog.set_title_silently(title)
        if installed or (prefix and prefix.rstrip("/") != default.rstrip("/")):
            dialog.entry_prefix.set_text(prefix)
        dialog._artwork_title = title
        self.run.set_sensitive(bool(format_title(title)))
        if not title:
            dialog.entry_title.grab_focus()
