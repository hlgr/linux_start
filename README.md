# Linux-Setup für GNOME und Cinnamon

Im Terminal als angemeldeter Benutzer starten. Die Skripte fragen bei Bedarf nach dem sudo-Passwort. Nur den Block für die eigene Distribution ausführen. Git lädt das Hauptskript und alle Dateien aus `intern/` gemeinsam herunter.

## [Ubuntu 26.04 LTS](https://github.com/hlgr/linux_start/tree/ubuntu)

Falls Git fehlt, zuerst `sudo apt update && sudo apt install git` ausführen.

### Ersteinrichtung

```bash
git clone --single-branch --branch ubuntu https://github.com/hlgr/linux_start.git "$HOME/linux_start-ubuntu" &&
cd "$HOME/linux_start-ubuntu" &&
bash ubuntu_start.sh
```

### Vorhandene Installation aktualisieren und Setup erneut starten

```bash
cd "$HOME/linux_start-ubuntu" &&
git pull --ff-only &&
bash ubuntu_start.sh
```

Wartungsmenü öffnen

```bash
bash "$HOME/linux_start-ubuntu/ubuntu_start.sh" --menue
```

## [Linux Mint 27 Cinnamon](https://github.com/hlgr/linux_start/tree/mint)

Falls Git fehlt, zuerst `sudo apt update && sudo apt install git` ausführen.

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

## [CachyOS](https://github.com/hlgr/linux_start/tree/cachy)

Falls Git fehlt, zuerst `sudo pacman -Syu --needed git` ausführen.

### Ersteinrichtung

```bash
git clone --single-branch --branch cachy https://github.com/hlgr/linux_start.git "$HOME/linux_start-cachy" &&
cd "$HOME/linux_start-cachy" &&
bash cachyos_start.sh
```

### Vorhandene Installation aktualisieren und Setup erneut starten

```bash
cd "$HOME/linux_start-cachy" &&
git pull --ff-only &&
bash cachyos_start.sh
```

Wartungsmenü öffnen

```bash
bash "$HOME/linux_start-cachy/cachyos_start.sh" --menue
```

Optional vor der Einrichtung die Paketnamen prüfen mit `bash "$HOME/linux_start-cachy/cachyos_start.sh" --check` im bereits geklonten Repository. Für Steam muss `multilib` aktiviert sein.

## Terminal leeren

Der Bash-Alias `cls` leert den Bildschirm und den Scrollback-Puffer. Neue Bash-Sitzungen laden ihn automatisch. In der laufenden Bash nach dem Setup einmal ausführen

```bash
source ~/.bashrc
```

## Separate Skripte für alle Distributionen

Im jeweiligen Projektordner ausführen (`cd ~/linux_start-ubuntu`, `cd ~/git/linux_start-mint` oder `cd ~/linux_start-cachy`). Beide Skripte sind optional.

**Praxis-VPN und Remmina für Remote Desktop**

Die Konfiguration liegt unter `~/Nextcloud/vpn.conf`. Ein Beispiel steht in der jeweiligen Branch-README. Zugangsdaten privat halten.

```bash
bash vpn.sh
```

**Standby-Fix für das ThinkPad T1g Gen 9**

Nur bei Bedarf auf diesem Modell ausführen.

```bash
bash t1g.sh
```
