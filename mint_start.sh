#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
parts=$PWD/intern
source "$parts/hardware.sh"
state=${XDG_STATE_HOME:-$HOME/.local/state}/mint-start
die() { echo "$*" >&2; exit 1; }
ask() { local reply; read -rp "$1 [j/N] " reply && [[ $reply == [jJ] ]]; }
part() { bash "$parts/$1.sh" "${@:2}"; }
install_downloader_binary() (
    set -e
    local name=$1 url=$2
    shift 2
    local bin="$HOME/.local/bin" staged target
    mkdir -p -- "$bin"
    target="$bin/$name"
    staged=$(mktemp "$bin/.$name.XXXXXXXX")
    trap 'rm -f -- "$staged"' EXIT
    curl -fsSL --retry 3 "$url" -o "$staged"
    chmod 755 "$staged"
    "$staged" "$@" --version
    if [[ -x $target ]] && cmp -s "$staged" "$target"; then exit 0; fi
    mv -fT -- "$staged" "$target"
)
install_yt_dlp() {
    install_downloader_binary yt-dlp https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_linux --ignore-config
}
install_downloaders() {
    local release_tag
    install_yt_dlp
    release_tag=$(curl -fsSL --retry 3 https://codeberg.org/api/v1/repos/mikf/gallery-dl/releases/latest |
        python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])')
    [[ $release_tag =~ ^v[0-9]+([.][0-9]+)+$ ]] || die "Unerwartete gallery-dl-Version: $release_tag"
    install_downloader_binary gallery-dl "https://codeberg.org/mikf/gallery-dl/releases/download/$release_tag/gallery-dl.bin"
}
install_jdownloader() {
    local app=org.jdownloader.JDownloader
    if ! command -v flatpak >/dev/null; then
        sudo apt-get update --error-on=any
        sudo apt-get install -y --no-remove flatpak
    fi
    sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    flatpak install --system --noninteractive --or-update flathub "$app"

    python3 - "$HOME/.var/app/$app/data/jdownloader/cfg" <<'PY'
import json
import sys
import tempfile
from pathlib import Path

directory = Path(sys.argv[1])
directory.mkdir(parents=True, exist_ok=True)
config = directory / "org.jdownloader.settings.GraphicalUserInterfaceSettings.json"
settings = json.loads(config.read_text()) if config.exists() else {}
ads = (
    "bannerenabled", "specialdealsenabled", "specialdealoboomdialogvisibleonstartup",
    "premiumalertetacolumnenabled", "premiumalertspeedcolumnenabled", "premiumalerttaskcolumnenabled",
)
if any(settings.get(key) is not False for key in ads):
    settings.update(dict.fromkeys(ads, False))
    with tempfile.NamedTemporaryFile(mode="w", dir=directory, delete=False) as tmp:
        json.dump(settings, tmp, ensure_ascii=False, indent=2)
        tmp.write("\n")
    Path(tmp.name).replace(config)
PY
}
firmware() {
    local rc=0
    fwupdmgr get-devices || return $?
    fwupdmgr refresh || { rc=$?; [[ $rc == 2 ]] || return "$rc"; }
    rc=0
    fwupdmgr get-updates || { rc=$?; [[ $rc == 2 ]] || return "$rc"; }
}
modem() {
    local list
    local -a indices
    list=$(mmcli -L)
    echo "$list"
    mapfile -t indices < <(sed -nE 's@.*Modem/([0-9]+).*@\1@p' <<<"$list")
    [[ ${#indices[@]} == 1 ]] || die 'Kein eindeutiges Modem gefunden.'
    sudo mmcli -m "${indices[0]}" --enable
}
configure_desktop() {
    part desktop-profil
    /usr/bin/python3 "$parts/cinnamon.py"
    xdg-settings set default-web-browser firefox.desktop || echo 'Standardbrowser in Cinnamon prüfen.'
}
menu() {
    local choice
    select choice in Diagnose Updates Firmwareprüfung Firmwareupdate Standby Cinnamon Modem ModemManager-Neustart Ende; do
        case "$choice" in
            Diagnose) part 03-diagnose ;;
            Updates)
                sudo nala upgrade
                flatpak update --system
                flatpak update --user
                install_downloaders ;;
            Firmwareprüfung) firmware ;;
            Firmwareupdate)
                firmware
                if ask 'Netzteil angeschlossen und Firmware installieren?'; then fwupdmgr update; fi ;;
            Standby) if ask 'Jetzt in Standby wechseln?'; then systemctl suspend; fi ;;
            Cinnamon) configure_desktop ;;
            Modem) if has_wwan; then modem; else echo 'Kein unterstütztes Modem erkannt.'; fi ;;
            ModemManager-Neustart) if has_wwan; then sudo systemctl restart ModemManager; mmcli -L; fi ;;
            Ende) return ;;
        esac
    done
}
if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    echo 'bash mint_start.sh [--check|--menue|--desktop|--artcraft|--downloader|--yt-dlp|--jdownloader]'
    exit
fi
[[ $EUID != 0 ]] || die 'Im Terminal als normaler Benutzer starten.'
source /etc/os-release
[[ $ID == linuxmint && ${VERSION_ID%%.*} == 27 && $(dpkg --print-architecture) == amd64 ]] ||
    die 'Linux Mint 27 auf amd64 erforderlich.'
if [[ -n ${UBUNTU_CODENAME:-} && $UBUNTU_CODENAME != resolute ]]; then
    die 'Unerwartete Ubuntu-Paketbasis. Erwartet wird resolute.'
fi
if [[ ${1:-} == --check ]]; then
    echo "System: $PRETTY_NAME"
    echo "Desktop: ${XDG_CURRENT_DESKTOP:-unbekannt}"
    [[ ${XDG_CURRENT_DESKTOP:-} == *Cinnamon* ]] || die 'Bitte in der Cinnamon-Sitzung starten.'
    if has_nvidia; then echo 'NVIDIA erkannt.'; fi
    if has_wwan; then echo 'Lenovo-WWAN erkannt.'; fi
    part systempakete --check
    exit
fi
case ${1:-} in
    ''|--desktop|--menue)
        [[ ${XDG_CURRENT_DESKTOP:-} == *Cinnamon* ]] || die 'Bitte in der Cinnamon-Sitzung starten.' ;;
    --artcraft|--downloader|--yt-dlp|--jdownloader) ;;
    *) die 'Unbekannte Option. Siehe --help.' ;;
esac
mkdir -p "$state"
exec 9>"$state/lock"
flock -n 9 || die 'Setup läuft bereits.'
if [[ ${1:-} == --desktop ]]; then configure_desktop; exit; fi
if [[ ${1:-} == --artcraft ]]; then
    part artcraft
    sudo apt-get update --error-on=any
    sudo apt-get install -y --no-remove artcraft-launcher photocraft lightcraft pdfcraft wordcraft deckcraft gridcraft
    exit
fi
if [[ ${1:-} == --downloader ]]; then install_downloaders; exit; fi
if [[ ${1:-} == --yt-dlp ]]; then install_yt_dlp; exit; fi
if [[ ${1:-} == --jdownloader ]]; then install_jdownloader; exit; fi
if [[ ${1:-} == --menue ]]; then menu; exit; fi
trap 'echo "Zum Fortsetzen erneut bash mint_start.sh aufrufen." >&2' ERR

betterbird=nein
fcc=nein
if ask 'Betterbird installieren?'; then betterbird=ja; fi
if has_wwan; then
    if ask 'Lenovo FCC/SAR-Unlock mit Lenovo-Suspend-Fix installieren?'; then fcc=ja; fi
else
    echo 'Lenovo-FCC übersprungen (kein Lenovo mit T99W696 erkannt).'
fi

part systempakete
if getent group nordvpn >/dev/null && ! id -nG | tr ' ' '\n' | grep -Fx nordvpn >/dev/null; then
    sudo usermod -aG nordvpn "$(id -un)"
fi
install_jdownloader
apps=(com.rtosta.zapzap org.equicord.equibop com.bambulab.BambuStudio org.videolan.VLC
    io.github.peazip.PeaZip com.github.tchx84.Flatseal com.spotify.Client)
if [[ $betterbird == ja ]]; then apps+=(eu.betterbird.Betterbird); fi
flatpak install --system --noninteractive --or-update flathub "${apps[@]}"
install_downloaders
configure_desktop
if [[ $fcc == ja ]]; then part 07-wwan; fi
firmware || echo 'Firmwareprüfung später im Menü wiederholen.'

cls_alias="alias cls=\"clear && printf '\\033[3J'\""
if [[ ! -f "$HOME/.bashrc" ]] || ! grep -Fxq "$cls_alias" "$HOME/.bashrc"; then
    printf '\n%s\n' "$cls_alias" >> "$HOME/.bashrc"
    echo 'cls ist eingerichtet. In der laufenden Bash mit »source ~/.bashrc« aktivieren.'
fi

echo 'Fertig. Bitte neu anmelden. Wartungsmenü bei Bedarf mit bash mint_start.sh --menue öffnen.'
if [[ -f /var/run/reboot-required ]]; then echo 'Linux Mint empfiehlt einen Neustart.'; fi
