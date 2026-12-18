#!/usr/bin/env bash
set -euo pipefail
source /etc/os-release
source "$(dirname -- "$0")/hardware.sh"
[[ $ID == linuxmint && ${VERSION_ID%%.*} == 27 && $(uname -m) == x86_64 ]] || exit 1
has_wwan || { echo 'Kein Lenovo-Modem 17cb:0308 erkannt.' >&2; exit 1; }
for pkg in lenovo-fccunlock lenovo-cfgservice; do
    if [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null || true) == installed ]]; then
        echo "WWAN bereits über $pkg eingerichtet. Prüfe den Status mit mmcli -L."
        exit 0
    fi
done
if [[ -x /opt/fcc_lenovo/configservice_lenovo ]] && systemctl is-enabled --quiet lenovo-cfgservice.service; then
    echo 'Lenovo-Konfigurationsdienst bereits eingerichtet.'
    exit 0
fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
git clone --depth 1 --branch v4.0.0 https://github.com/lenovo/lenovo-wwan-unlock.git "$tmp/lenovo"
cd "$tmp/lenovo"
[[ $(git rev-parse HEAD) == 2d0bc9e8b2b80a75ac7f122440f9bca9db22f98c ]] || {
    echo 'Unerwarteter Lenovo-Release.' >&2
    exit 1
}
# Mint nutzt das Ubuntu-Verzeichnis für ModemManager. Nur die temporäre Kopie anpassen.
[[ -d /usr/lib/x86_64-linux-gnu/ModemManager ]] || { echo 'ModemManager-Pfad fehlt.' >&2; exit 1; }
sed -i 's/^OS_UBUNTU="Ubuntu"$/OS_UBUNTU="Linux Mint"/; s/^systemctl enable /sudo systemctl enable /' fcc_unlock_setup.sh
bash -e ./fcc_unlock_setup.sh
if [[ ! -x /opt/fcc_lenovo/configservice_lenovo ]] || ! systemctl is-enabled --quiet lenovo-cfgservice.service; then
    echo 'Lenovo-Dienst nicht eingerichtet. Bitte Installation prüfen.' >&2
    exit 1
fi
echo 'Nach dem Neustart mit mmcli -L prüfen.'
