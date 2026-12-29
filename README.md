# CachyOS mit GNOME

Für x86_64 und eine bereits laufende GNOME-Sitzung. Im Terminal als normaler Benutzer starten. Das Verzeichnis `intern` muss neben dem Hauptskript liegen.

```bash
git clone --branch cachy --single-branch https://github.com/hlgr/linux_start.git cachyos-setup
cd cachyos-setup
bash cachyos_start.sh --check
bash cachyos_start.sh
```

Der Bash-Alias `cls` leert den Bildschirm und den Scrollback-Puffer. Neue Bash-Sitzungen laden ihn automatisch. In der laufenden Bash nach dem Setup einmal ausführen

```bash
source ~/.bashrc
```

`--check` liest die Hardware und prüft Paketnamen in den lokalen Pacman-Datenbanken. Es installiert nichts und löst keine Abhängigkeiten auf. Auf einer frischen Installation ohne Paketlisten zuerst ein vollständiges Update mit `sudo pacman -Syu` durchführen. Für Steam muss `[multilib]` aktiviert sein.

Der normale Lauf aktualisiert das ganze System. Pacman fragt vor der Transaktion nach. Bereits aktuelle Pakete überspringt es. Die Desktop-Vorgaben werden bei jedem Lauf erneut gesetzt. Bei optionalen Fragen bedeutet Enter überspringen. Vorhandene Programme bleiben installiert. Nach der Einrichtung neu anmelden, bei Kernel-, Treiber- oder WWAN-Änderungen neu starten.

## Was aus dem Ubuntu-Setup bleibt

| Bereich | Umsetzung |
|---|---|
| Paketverwaltung | Pacman mit vollständigem Upgrade. APT, Nala, PPAs, Snap-Regeln, DEB-Reparaturen, Ubuntu-Sitzung und alte Fortschrittsmarken entfallen. |
| Anwendungen | Firefox mit Deutsch als zusätzlichem Sprachpaket und als Standardbrowser, Nextcloud mit Nautilus-Integration, GNOME Software, Tweaks, Terminal, Sushi, Showtime und Ptyxis. |
| Archive | File Roller, 7zip und unrar über Pacman. Für den RAR-Packer `rar` prüft das Setup zuerst die aktivierten Paketquellen und verwendet bei Bedarf das AUR über paru oder yay. |
| Werkzeuge | Fastfetch, CIFS, NFS, FFmpeg, GStreamer-Codecs, Firmware- und Grafikdiagnose. yt-dlp mit Deno sowie gallery-dl erhalten Updates über Pacman. Alte Downloads unter ~/.local/bin können Vorrang haben. Mit `type -a yt-dlp gallery-dl` prüfen. |
| Desktop-Apps | Flatseal, PeaZip, ZapZap, Equibop, Bambu Studio, VLC und Spotify. Betterbird optional. Die native VLC-Installation enthält auch `vlc-plugins-all`. |
| JDownloader | Systemweit über Flathub mit den bisherigen Werbeeinstellungen im Flatpak-Profil. Vor dem Lauf schließen. |
| Weitere Quellen | [ChatGPT](https://learn.chatgpt.com/docs/linux/linux-app) optional über das als root ausgeführte OpenAI-Skript mit signierter Pacman-Quelle. [ArtCraft](https://getartcraft.com/linux) optional über das Hersteller-Flatpak-Repository mit Launcher, PhotoCraft, LightCraft, PDFCraft, WordCraft, DeckCraft und GridCraft. |
| NordVPN | Optional mit GUI, Dienst und Gruppenmitgliedschaft. Nach der Neuanmeldung anmelden. Das Praxis-VPN ist davon unabhängig. |
| Mobilfunk | Bei Lenovo mit PCI 17cb:0308 ModemManager und Diagnosewerkzeuge. Optional [lenovo-wwan-unlock](https://aur.archlinux.org/packages/lenovo-wwan-unlock) mit Lenovo-Dienst. Der Ubuntu-Installer entfällt. Bei funktionierendem WWAN überspringen. Keine pauschale Änderung von PCI-Wakeup. |

Bei neuen Anwendungen gilt **native Pakete vor Flatpak vor AUR**. Für die Desktop-Apps prüft das Setup nach dem Systemupdate die aktivierten Pacman-Quellen und verwendet sonst Flathub. Eine bereits erkannte Installation bleibt erhalten. PeaZip kommt bevorzugt als `peazip`, ersatzweise als `io.github.peazip.PeaZip`. Das AUR wird für diese Apps nicht verwendet. Ein Installationsfehler führt zu einer Meldung.

Für NordVPN und Lenovo sucht das Skript zuerst in den aktivierten Paketquellen. Bei Bedarf verwendet es paru oder yay für das AUR. Build-Dateien vor der Bestätigung prüfen. Fehlschläge bei einzelnen Apps werden am Ende aufgelistet.

## GNOME

Adwaita, Cantarell 11, klassisches Touchpad-Scrollen, AppIndicator, acht Tastenkürzel einschließlich Super und Pfeiltasten sowie Ptyxis mit weißer Schrift auf Schwarz in Monospace 11. Andere Shell-Erweiterungen bleiben installiert. Das Skript aktiviert Benutzererweiterungen global und ersetzt die Favoriten.

| Gerät | Favoriten in Reihenfolge |
|---|---|
| X1 Carbon, X1 Yoga, T1g | Firefox, Betterbird, Dateien, Ptyxis, ZapZap, ChatGPT, Steam |
| Legion, XMG und andere | Firefox, Steam, Dateien, Ptyxis, ZapZap, Equibop, ChatGPT |

Fehlende Apps bleiben unsichtbar. Die erste Sicherung unter `$XDG_STATE_HOME/cachyos-start/gnome` (standardmäßig unter ~/.local/state) enthält Design, Tastenkürzel, Scrollrichtung, Favoriten und Erweiterungslisten. Das Wartungsmenü kann diese Werte wiederherstellen. Browserwahl, Terminalpriorität und Ptyxis-Profil bleiben dabei erhalten.

## Gaming und Grafik

Auf CachyOS installiert das Setup automatisch `cachyos-gaming-applications`. Pacman installiert damit auch `cachyos-gaming-meta`, Steam, MangoHud (64 und 32 Bit), Lutris und den Heroic Games Launcher.

Wer auf einem bereits eingerichteten CachyOS nur die Gaming-Pakete ergänzen möchte, kann sie mit dem regulären Systemupdate installieren.

```bash
sudo pacman -Syu --needed cachyos-gaming-applications
```

Die PCI-Erkennung ergänzt Intel-, AMD- und NVIDIA-Bibliotheken einschließlich 32 Bit auch für Hybridgeräte. Das X1 Carbon Gen 14 verwendet die integrierte Intel Arc B390. Die automatische Erkennung genügt. Bildfrequenz in GNOME einstellen. Kernel, Bootparameter, Energiesparoptionen, Secure Boot und Grafikmodus bleiben unter deiner Kontrolle.

Auf CachyOS die NVIDIA-Treiber über die [Hardwareverwaltung](https://wiki.cachyos.org/de/features/chwd/chwd/) einrichten. Das Skript geht bei NVIDIA von der regulären aktuellen Treiberreihe aus. Nach dem Neustart mit `nvidia-smi` und der Diagnose prüfen. Bei Bedarf in Steam `prime-run %command%` oder `prime-run mangohud %command%` verwenden.

## Separate Skripte

Beide laufen ausschließlich bei manuellem Aufruf.

* `bash vpn.sh` installiert NetworkManager mit strongSwan, Remmina, FreeRDP und Schlüsselbund-Unterstützung. Das bestehende Format von `~/Nextcloud/vpn.conf` bleibt erhalten. Gleichnamige eindeutige strongSwan-Profile werden aktualisiert. Verbindung anschließend in GNOME starten. Das Autoconnect-Feld allein garantiert bei VPNs keinen automatischen Aufbau. Ein eingetragener Schlüssel steht in der synchronisierten Datei und wird an NetworkManager übergeben. Für die Abfrage über den Schlüsselbund leer lassen. Datei privat halten und nie einchecken.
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

## VRipper

Das Setup und „Updates“ im Wartungsmenü prüfen die [neueste stabile Version](https://github.com/dev-claw/vripper-project/releases/latest). CachyOS nutzt das offizielle Linux-ZIP mit enthaltener Java-Laufzeit. Das Programm liegt unter `~/.local/opt/vripper` und erscheint im GNOME-Anwendungsmenü. Die Einstellungen bleiben unter `~/.config/vripper` erhalten. Das Skript prüft bei jedem Download den SHA-256-Wert von GitHub.

Für eine separate Installation oder Aktualisierung VRipper schließen und im Projektordner ausführen

```bash
bash cachyos_start.sh --vripper
```

## Wartung

`bash cachyos_start.sh --menue` bietet Updates, Diagnose, Firmwareprüfung und separat bestätigte Firmwareinstallation, Standby-Test, Desktop und Mobilfunk. Updates nutzen paru oder yay, falls vorhanden, sonst Pacman. Beide Flatpak-Bereiche werden aktualisiert. Einzelaufrufe sind mit `--desktop`, `--chatgpt`, `--artcraft`, `--jdownloader`, `--downloader` und `--yt-dlp` möglich.
