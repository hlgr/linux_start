#!/usr/bin/env bash
set -euo pipefail
die() { echo "VRipper: $*" >&2; exit 1; }
(( EUID != 0 )) || die 'Als normaler Benutzer starten.'
[[ $(uname -m) == x86_64 ]] || die 'x86_64 erforderlich.'
asset=vripper-linux-portable.zip
legacy=vripper-linux-portable-VERSION.zip
get() { curl --proto '=https' -fsSL --retry 3 --connect-timeout 15 --max-time 300 "$@"; }
repo=dev-claw/vripper-project
release=$(get "https://api.github.com/repos/$repo/releases/latest" | python3 -c '
import json, re, sys
data = json.load(sys.stdin)
tag = data["tag_name"]
if data["draft"] or data["prerelease"] or not re.fullmatch(r"v?[0-9]+(?:[.][0-9]+)+", tag):
    sys.exit("VRipper: Unerwartete Release-Version.")
version = tag.lstrip("v")
names = {sys.argv[1], sys.argv[2].replace("VERSION", version)}
assets = [a for a in data["assets"] if a["name"] in names and a["state"] == "uploaded"]
if len(assets) != 1 or not re.fullmatch(r"sha256:[0-9a-f]{64}", assets[0].get("digest") or ""):
    sys.exit("VRipper: Kein eindeutiger Linux-Download mit SHA-256 gefunden.")
print(tag, assets[0]["name"], assets[0]["digest"][7:])
' "$asset" "$legacy")
read -r tag name sha <<< "$release"
version=${tag#v}
download() {
    get "https://github.com/$repo/releases/download/$tag/$name" -o "$1"
    printf '%s  %s\n' "$sha" "$1" | sha256sum --check --status || die 'SHA-256 stimmt nicht überein.'
}

root="$HOME/.local/opt/vripper"
app="$root/current"
desktop="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$root" "$desktop"
tmp=$(mktemp -d "$root/.install.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
if [[ ! -x $app/bin/VRipper || ! -f $app/.sha256 || $(<"$app/.sha256") != "$sha" ]]; then
    download "$tmp/vripper.zip"
    if command -v bsdtar >/dev/null; then
        bsdtar -xf "$tmp/vripper.zip" -C "$tmp"
    else
        unzip -q "$tmp/vripper.zip" -d "$tmp"
    fi
    new="$tmp/VRipper"
    [[ -x $new/bin/VRipper && -f $new/lib/VRipper.png && -f $new/lib/app/vripper-gui.jar ]] ||
        die 'Unbekannter Aufbau des Linux-Archivs.'
    # Wie beim DEB das Benutzerprofil außerhalb des austauschbaren Programmordners speichern.
    sed -i 's/^java-options=-Dvripper\.portable=true$/java-options=-Dvripper.portable=false/' "$new/lib/app/VRipper.cfg"
    printf '%s\n' "$sha" > "$new/.sha256"
    old=$(readlink "$app" || true)
    target="release-${tmp##*.}"
    mv -T "$new" "$root/$target"
    ln -s "$target" "$tmp/current"
    mv -Tf "$tmp/current" "$app"
    if [[ $old =~ ^release-[[:alnum:]]{8}$ && -f $root/$old/.sha256 ]]; then
        rm -rf -- "$root/$old"
    fi
fi
cat > "$desktop/vripper.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=VRipper
Exec="$app/bin/VRipper"
Icon=$app/lib/VRipper.png
Terminal=false
Categories=Utility;
StartupWMClass=me.vripper.gui.VripperGuiApplication
DESKTOP
echo "VRipper $version ist im Anwendungsmenü verfügbar."
