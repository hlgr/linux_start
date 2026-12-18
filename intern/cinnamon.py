"""Desktop-Vorgaben für Linux Mint 27 Cinnamon."""
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from gi.repository import Gio

GROUP = "grouped-window-list@cinnamon.org"


def favorites():
    dmi = Path("/sys/class/dmi/id")
    thinkpad = any(path.is_file() and "thinkpad" in path.read_text().lower()
                   for path in (dmi / "product_family", dmi / "product_version", dmi / "product_name"))
    files = subprocess.run(["dpkg-query", "-L", "chatgpt"], capture_output=True, text=True)
    chatgpt = next((Path(p).name for p in files.stdout.splitlines()
                    if p.startswith("/usr/share/applications/") and p.endswith(".desktop")
                    and "chatgpt" in p.lower()), "chatgpt.desktop")
    steam = "steam.desktop"
    apps = ["firefox.desktop", "eu.betterbird.Betterbird.desktop" if thinkpad else steam,
            "nemo.desktop", "org.gnome.Ptyxis.desktop", "com.rtosta.zapzap.desktop"]
    apps.extend([chatgpt, steam] if thinkpad else ["org.equicord.equibop.desktop", chatgpt])
    return apps


def pin_apps(path, apps):
    data = json.loads(path.read_text())
    pins = data.get("pinned-apps")
    if not isinstance(pins, dict) or not isinstance(pins.get("value"), list):
        print(f"Unbekanntes Format der Fensterliste in {path}. Bitte manuell prüfen.")
        return
    if pins["value"] == apps:
        return
    backup = path.with_suffix(".json.mint-start.bak")
    if not backup.exists():
        shutil.copy2(path, backup)
    pins["value"] = apps
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as tmp:
        json.dump(data, tmp, ensure_ascii=False, indent=4)
        tmp.write("\n")
    Path(tmp.name).replace(path)


def configure():
    terminal = Gio.Settings.new("org.cinnamon.desktop.default-applications.terminal")
    terminal.set_string("exec", "ptyxis")
    terminal.set_string("exec-arg", "--")
    wm = Gio.Settings.new("org.cinnamon.desktop.keybindings.wm")
    for direction in ("Up", "Down"):
        key = "push-tile-" + direction.lower()
        wm.set_strv(key, [v for v in wm.get_strv(key) if v != "<Super>" + direction])
    for key, shortcuts in {
        "push-tile-left": ["<Super>Left"],
        "push-tile-right": ["<Super>Right"],
        "maximize": ["<Super>Up"],
        "unmaximize": ["<Super>Down", "<Alt>F5"],
        "switch-windows": ["<Alt>Tab", "<Super>Tab"],
        "switch-windows-backward": ["<Shift><Alt>Tab", "<Shift><Super>Tab"],
    }.items():
        wm.set_strv(key, shortcuts)
    media = Gio.Settings.new("org.cinnamon.desktop.keybindings.media-keys")
    media.set_strv("screensaver", ["<Super>l", "XF86ScreenSaver"])
    shell = Gio.Settings.new("org.cinnamon")
    apps = favorites()
    shell.set_strv("favorite-apps", apps)
    Gio.Settings.sync()
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    directory = config / "cinnamon" / "spices" / GROUP
    for applet in shell.get_strv("enabled-applets"):
        fields = applet.split(":")
        if len(fields) < 4 or fields[3] != GROUP:
            continue
        instance = fields[4] if len(fields) > 4 else ""
        paths = [directory / f"{instance}.json"] if instance.isdigit() else list(directory.glob("[0-9]*.json"))
        if not paths or not all(path.is_file() for path in paths):
            print("Fensterliste noch nicht initialisiert. Nach Neuanmeldung bash mint_start.sh --desktop ausführen.")
            continue
        for path in paths:
            pin_apps(path, apps)


if __name__ == "__main__":
    configure()
