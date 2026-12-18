#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
source ./hardware.sh
packages=(iw rfkill dconf-cli nala flatpak fwupd wget curl gnupg git pciutils usbutils
    vainfo mesa-utils ubuntu-drivers-common vulkan-tools mokutil mesa-vulkan-drivers mangohud
    libvulkan1 firefox nextcloud-desktop nemo-nextcloud ptyxis python3-gi xdg-utils
    mint-meta-codecs ffmpeg fastfetch cifs-utils nfs-common unrar rar 7zip file-roller)
if has_wwan; then packages+=(modemmanager libmbim-utils libqmi-utils dmidecode); fi
if [[ ${1:-} == --check ]]; then
    echo 'Prüfe Mint- und Ubuntu-Pakete anhand der lokalen APT-Listen.'
    apt-get -s install "${packages[@]}"
    exit
fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
chmod 755 "$tmp"
sudo -v
# Nur auf reduzierten Mint-Installationen erforderlich.
missing=()
for pair in 'ubuntu-drivers ubuntu-drivers-common' 'wget wget' 'gpg gnupg'; do
    read -r cmd pkg <<< "$pair"
    command -v "$cmd" >/dev/null || missing+=("$pkg")
done
if (( ${#missing[@]} )); then
    sudo apt-get update
    sudo apt-get install -y --no-remove "${missing[@]}"
fi
sudo dpkg --add-architecture i386
bash artcraft.sh
if ! grep -RqsE '^([[:space:]]*deb |URIs:).*repo\.nordvpn\.com/deb/nordvpn' /etc/apt/sources.list.d --include='*.sources' --include='*.list'; then
    wget -O "$tmp/nordvpn.asc" https://repo.nordvpn.com/gpg/nordvpn_public.asc
    sudo install -m 644 "$tmp/nordvpn.asc" /etc/apt/keyrings/nordvpn.asc
    echo 'deb [arch=amd64 signed-by=/etc/apt/keyrings/nordvpn.asc] https://repo.nordvpn.com/deb/nordvpn/debian stable main' > "$tmp/nordvpn.list"
    sudo install -m 644 "$tmp/nordvpn.list" /etc/apt/sources.list.d/nordvpn.list
fi
sudo apt-get update --error-on=any
firefox_version=$(LC_ALL=C apt-cache policy firefox | awk '$1=="Candidate:" {print $2}')
if [[ -z $firefox_version || $firefox_version == '(none)' || $firefox_version == *snap* ]]; then
    echo 'Bitte die Linux-Mint-Paketquelle für Firefox prüfen.' >&2
    exit 1
fi
wget -O "$tmp/chatgpt.deb" https://persistent.oaistatic.com/codex-app-prod/linux/deb/latest/chatgpt_amd64.deb
wget -O "$tmp/steam.deb" https://repo.steampowered.com/steam/archive/stable/steam_latest.deb
chmod 644 "$tmp"/*.deb
[[ $(dpkg-deb -f "$tmp/chatgpt.deb" Package) == chatgpt ]]
[[ $(dpkg-deb -f "$tmp/steam.deb" Package) == steam-launcher ]]
gpu=()
if has_nvidia; then
    # Steam benötigt dieselbe GBM-Version für beide Architekturen.
    gbm_version=$(LC_ALL=C apt-cache policy libgbm1:i386 | awk '$1=="Candidate:" {print $2}')
    gbm_installed=$(dpkg-query -W -f='${Version}' libgbm1:amd64 2>/dev/null || true)
    if [[ -z $gbm_version || $gbm_version == "(none)" ]] ||
        ! LC_ALL=C apt-cache madison libgbm1:amd64 | awk -F'|' -v v="$gbm_version" '{gsub(/[[:space:]]/, "", $2); if ($2==v) found=1} END {exit !found}' ||
        { [[ -n $gbm_installed ]] && dpkg --compare-versions "$gbm_version" lt "$gbm_installed"; }; then
        apt-cache policy libgbm1:amd64 libgbm1:i386
        echo 'Keine passende GBM-Version für amd64 und i386 ohne Downgrade. Bitte die Ubuntu-Paketquellen prüfen.' >&2
        exit 1
    fi
    # Die Mesa-Bibliotheken sind untereinander an dieselbe Version gebunden.
    gpu+=("libgbm1:amd64=$gbm_version" "libgbm1:i386=$gbm_version"
          "mesa-libgallium:amd64=$gbm_version" "mesa-libgallium:i386=$gbm_version")
    while read -r pkg arch; do
        gpu+=("$pkg:$arch=$gbm_version")
    done < <(dpkg-query -W -f='${source:Package} ${Package} ${Architecture} ${db:Status-Status}\n' |
        awk '$1=="mesa" && $4=="installed" && ($3=="amd64" || $3=="i386") && $2!="libgbm1" && $2!="mesa-libgallium" {print $2, $3}')
    recommended=$(sudo env LC_ALL=C NO_COLOR=1 ubuntu-drivers list --recommended || true)
    driver=$(grep -Eo 'nvidia-driver-[0-9]+(-open)?([[:space:]]|$)' <<< "$recommended" | awk '{print $1}' | sort -u || true)
    if [[ $driver =~ ^nvidia-driver-([0-9]+)(-open)?$ ]]; then
        branch=${BASH_REMATCH[1]}
        gpu+=("$driver" "libnvidia-gl-$branch:i386")
        module=$(grep -Eo "linux-modules-nvidia-${driver#nvidia-driver-}-[[:alnum:].+-]+" <<< "$recommended" | sort -u || true)
        if [[ $module =~ ^linux-modules-nvidia-[[:alnum:].+-]+$ ]]; then
            gpu+=("$module")
        elif ! dpkg-query -W -f='${db:Status-Status}' "$driver" 2>/dev/null | grep -qx installed; then
            sudo ubuntu-drivers install --recommended
        fi
    else
        # Auch abweichende Paketnamen und Ausgabeformate dem Ubuntu-Werkzeug überlassen.
        sudo ubuntu-drivers install --recommended
        installed=$(dpkg-query -W -f='${Package} ${Architecture} ${db:Status-Status}\n' 'libnvidia-gl*')
        gl=$(awk '$2=="amd64" && $3=="installed" && $1 ~ /^libnvidia-gl(-[0-9]+)?$/ {print $1}' <<< "$installed")
        [[ $gl =~ ^libnvidia-gl(-[0-9]+)?$ ]] || { echo 'NVIDIA-Bibliothek nicht eindeutig.' >&2; exit 1; }
        gpu+=("$gl:i386")
    fi
else
    gpu+=(mesa-vulkan-drivers:i386)
fi
packages+=(libvulkan1:i386 nordvpn-gui artcraft-launcher photocraft lightcraft pdfcraft wordcraft deckcraft gridcraft)
if apt-cache show firefox-locale-de >/dev/null 2>&1; then packages+=(firefox-locale-de); fi
# Ein Vorgang für Systemupgrade, Paketliste, lokale DEBs und Grafikbibliotheken.
# Beim Wechsel der Codec-Variante kann APT die normale Bibliothek ersetzen.
# In diesem Fall den vollständigen Änderungsplan einmal bestätigen lassen.
opts=(-y --no-remove)
if dpkg-query -W -f='${Package} ${db:Status-Status}\n' 'libavcodec[0-9]*' 2>/dev/null |
    awk '$2=="installed" {found=1} END {exit !found}'; then
    opts=()
fi
transaction=(dist-upgrade "${packages[@]}" "${gpu[@]}" "$tmp/chatgpt.deb" "$tmp/steam.deb")
if ! sudo apt-get -s "${opts[@]}" "${transaction[@]}" > "$tmp/apt-plan" 2>&1; then
    cat "$tmp/apt-plan" >&2
    apt-cache policy libgbm1:{amd64,i386} mesa-libgallium:{amd64,i386} libllvm22:{amd64,i386}
    echo 'Zurückgehaltene Pakete (apt-mark showhold):'
    apt-mark showhold
    exit 1
fi
sudo apt-get "${opts[@]}" "${transaction[@]}"
