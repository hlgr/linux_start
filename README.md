# Linux Mint 27 „Adrien“ mit Cinnamon

Für die 64-Bit-Edition mit Ubuntu-Basis Resolute. Das Setup als angemeldeter Benutzer im Cinnamon-Terminal ausführen. Falls Git fehlt, zuerst `sudo apt update && sudo apt install git` ausführen.

### Ersteinrichtung

```bash
mkdir -p "$HOME/git" &&
git clone --single-branch --branch mint https://github.com/hlgr/linux_start.git "$HOME/git/linux_start-mint" &&
cd "$HOME/git/linux_start-mint" &&
bash mint_start.sh
```

Für einen optionalen Pakettest vor dem Setup im geklonten Ordner `bash mint_start.sh --check` ausführen.

### Vorhandene Installation aktualisieren und Setup erneut starten

```bash
cd "$HOME/git/linux_start-mint" &&
git pull --ff-only &&
bash mint_start.sh
```

Wartungsmenü öffnen

```bash
bash "$HOME/git/linux_start-mint/mint_start.sh" --menue
```

## Ablauf

`--check` prüft die Systemversion, zeigt Desktop und erkannte NVIDIA- und Lenovo-WWAN-Hardware an und simuliert die Installation der Basispakete mit den lokalen APT-Listen. Bei veralteten Listen zuerst `sudo apt update` ausführen. Der Test umfasst keine externen Paketquellen, lokalen DEBs, Flatpaks oder Treiberinstallationen.

Beim normalen Start sind Betterbird und bei passendem Lenovo-Modem der FCC/SAR-Unlock optional. Mit **j** auswählen oder mit **Enter** überspringen. Das Skript aktualisiert das System, richtet die Herstellerquellen ein und zeigt bei Paketkonflikten den APT-Plan. JDownloader vor dem Lauf schließen. Nach der Einrichtung neu anmelden, bei Treiber- oder WWAN-Änderungen neu starten.

## Programme

- Mint-Firefox als Standardbrowser, Nextcloud mit Nemo-Integration, Ptyxis, Nala, Flatpak, Firmware- und Grafikdiagnose, Fastfetch, CIFS, NFS, FFmpeg und Mint-Multimedia-Codecs.
- Archive mit `unrar`, `rar`, `7zip`, File Roller und PeaZip.
- Steam und ChatGPT als Hersteller-DEBs. NordVPN mit GUI und ArtCraft mit Launcher, PhotoCraft, LightCraft, PDFCraft, WordCraft, DeckCraft und GridCraft über die jeweiligen APT-Quellen.
- Systemweit über Flathub kommen ZapZap, Equibop, Bambu Studio, VLC, Spotify, PeaZip, Flatseal, JDownloader mit reduzierter Werbung und optional Betterbird.
- yt-dlp und gallery-dl unter `~/.local/bin`. Der Bash-Alias `cls` leert Bildschirm und Scrollback. Für die laufende Bash nach dem Setup `source ~/.bashrc` ausführen.

## Cinnamon

Jeder normale Lauf setzt die Favoriten im Menü und in der gruppierten Fensterliste. Die erste Sicherung der Applet-Datei liegt als `*.json.mint-start.bak` neben dem Original unter `~/.config/cinnamon/spices/grouped-window-list@cinnamon.org/`. Fehlt ein Starter, können die sichtbaren Symbole zusammenrücken.

| Platz | ThinkPads | Legion und XMG |
|---|---|---|
| 1 | Firefox | Firefox |
| 2 | Betterbird | Steam |
| 3 | Nemo | Nemo |
| 4 | Ptyxis | Ptyxis |
| 5 | ZapZap | ZapZap |
| 6 | ChatGPT | Equibop |
| 7 | Steam | ChatGPT |

Ptyxis wird Standardterminal mit weißer Schrift auf Schwarz in Monospace 11. Klassisches Touchpad-Scrollen, Super + links/rechts zum Kacheln, Super + oben/unten zum Maximieren und Wiederherstellen, Alt oder Super + Tab zum Fensterwechsel und Super + L zum Sperren. Die Desktop-Vorgaben lassen sich mit `bash mint_start.sh --desktop` erneut anwenden.

## Grafik und Mobilfunk

Das Setup aktiviert i386 für Steam und ergänzt Vulkan, Mesa und MangoHud. Bei sichtbarer NVIDIA-GPU nutzt es die Treiberempfehlung von ubuntu-drivers und passende 32-Bit-Bibliotheken. Nach dem Neustart über das Wartungsmenü prüfen. Falls nötig, in den Steam-Startoptionen des Spiels verwenden

```text
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only %command%
```

Der optionale Lenovo-Schritt für PCI `17cb:0308` nutzt eine temporäre Kopie des auf einen festen Commit geprüften Lenovo-Installers v4.0.0. Die lokale Anpassung wählt für Mint den Ubuntu-Pfad von ModemManager. Der Installer richtet den Lenovo-Dienst ein und führt den Lenovo-Suspend-Fix aus. Bei funktionierendem WWAN überspringen. Nach dem Neustart mit `mmcli -L` prüfen.

## Wartung

Das Menü bietet Diagnose, Updates, Firmwareprüfung und separat bestätigte Firmwareinstallation, Standby-Test, Desktop und Modemverwaltung. Einzeln verfügbar sind auch `--artcraft`, `--downloader`, `--yt-dlp` und `--jdownloader`.

## Separate Skripte

Beide laufen ausschließlich bei manuellem Aufruf.

* `bash vpn.sh` installiert das strongSwan-Plugin für NetworkManager sowie Remmina mit RDP- und Schlüsselbund-Unterstützung. Das bestehende Format von `~/Nextcloud/vpn.conf` bleibt erhalten. Gleichnamige eindeutige strongSwan-Profile werden aktualisiert. Verbindung anschließend im Netzwerkmenü von Cinnamon starten. Das Autoconnect-Feld allein garantiert bei VPNs keinen automatischen Aufbau. Ein eingetragener Schlüssel steht in der synchronisierten Datei und wird an NetworkManager übergeben. Für die Abfrage über den Schlüsselbund leer lassen. Datei privat halten und nie einchecken.
* `bash t1g.sh` nur bei Bedarf auf dem T1g Gen 9 ausführen. Prüft Modell und Intel-Port 0000:00:1c.4 (8086:e33c). Der systemd-Hook deaktiviert dessen Wakeup vor jedem Standby. Zum Rückbau `sudo rm /usr/lib/systemd/system-sleep/t1g-rp05-wakeup` und neu starten.

Beispiel für die vorhandene VPN-Datei mit Platzhaltern

```ini
[vpn]
name = Praxis
server = vpn.example.org
remote_id = vpn.example.org
local_id = eigene-id
type = ikev2
authentication = psk
user_authentication = none
proxy = none
certificate = false
virtual_ip = true
autoconnect = false
shared_secret =
```
