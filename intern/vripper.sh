#!/usr/bin/env bash
set -euo pipefail
die() { echo "VRipper: $*" >&2; exit 1; }
(( EUID != 0 )) || die 'Als normaler Benutzer starten.'
[[ $(uname -m) == x86_64 ]] || die 'x86_64 erforderlich.'
if ! command -v curl >/dev/null; then sudo apt-get install -y --no-remove curl; fi
asset=vripper-linux-amd64.deb
legacy=vripper-linux-VERSION_amd64.deb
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

installed=$(dpkg-query -W -f='${db:Status-Status} ${Version}' vripper 2>/dev/null || true)
if [[ $installed == installed\ * ]] && dpkg --compare-versions "${installed#installed }" ge "$version"; then
    echo "VRipper ${installed#installed } ist bereits installiert."
    exit 0
fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
deb="$tmp/vripper.deb"
download "$deb"
[[ $(dpkg-deb -f "$deb" Package) == vripper && $(dpkg-deb -f "$deb" Architecture) == amd64 ]] ||
    die 'Unerwartetes DEB-Paket.'
pkgversion=$(dpkg-deb -f "$deb" Version)
[[ ${pkgversion%-*} == "$version" ]] || die 'Paketversion passt nicht zum Release.'
# APT muss das lokale Paket als Benutzer _apt lesen können.
chmod 755 "$tmp"
chmod 644 "$deb"
sudo apt-get install -y --no-remove "$deb"
