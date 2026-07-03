# lofi-atc-mixer
Terminal-TUI für Lofi, Live-ATC & Ambient Sounds. Features: Native fzf-Menüs, asynchrone Statusleiste, integrierter Cava-Visualizer und dynamische VHF-Radio-Filter. Gebaut für KDE Konsole auf Arch/CachyOS.

## ✨ Features
* **Multi-Layer Audio:** Steuere Lofi-Beats, Tower-Funk und Ambient-Sounds (Regen, Café) unabhängig voneinander.
* **Dynamisches TUI:** Elegante, farbcodierte `fzf`-Menüs mit dynamisch an die Terminalbreite angepasstem Rahmen.
* **Lautstärke-Balken:** Balkenanzeige statt reiner Prozentzahl, plus kurzes Aufblitzen der gerade veränderten Spur.
* **Integrierter Visualizer:** Nativer `cava` Audio-Visualizer, der direkt im Terminal läuft und sich an die Fensterbreite anpasst.
* **Asynchrone Statusleiste:** Flüssige UI-Updates mit Live-Verbindungsstatus (`[LIVE]`, `[LOAD]`, `[FAIL]`) sowie Zulu-Uhrzeit.
* **Selbstheilende Streams:** Hängt ein Layer dauerhaft im `[FAIL]`-Status, wird der zugehörige mpv-Prozess automatisch neu gestartet.
* **Sanftes Fading:** Streams blenden beim Start sanft ein, Mute/Unmute läuft als Fade statt hartem Schnitt.
* **Musik-Filter-Presets:** `F` schaltet zyklisch zwischen VHF-Funk, Vinyl, AM-Radio, Unterwasser und Aus um.
* **Resume Last Session:** Merkt sich die letzte Kombination + Lautstärken und bietet sie beim nächsten Start zur Fortsetzung an.
* **Eigene Streams:** Zusätzliche Musik-/Ambience-/ATC-Quellen lassen sich in `~/.config/lofi-atc/streams.conf` eintragen, ohne das Skript zu editieren.
* **Konsole-Integration:** Setzt den Tab-Titel auf die aktuelle Kombination und reagiert auf Terminal-Resize (`SIGWINCH`).
* **MPRIS (optional):** Ist das AUR-Paket `mpv-mpris` installiert, wird es automatisch für die Musikspur geladen (Medientasten/Plasma-Widget).
* **Hörzeit-Statistik:** Zeigt beim Beenden an, wie lange in dieser Sitzung gehört wurde.

## 🛠️ Voraussetzungen (Dependencies)
Das Skript nutzt leichtgewichtige CLI-Tools. Stelle sicher, dass folgende Pakete installiert sind:

Auf **Arch Linux / CachyOS**:
```bash
sudo pacman -S mpv yt-dlp fzf socat cava
```
`mpv`, `yt-dlp`, `fzf` und `socat` sind Pflicht (das Skript prüft das beim Start selbst und bricht mit klarer Fehlermeldung ab). `cava` ist optional (Visualizer). Optional für MPRIS/Medientasten: `mpv-mpris` aus dem AUR.

## 🚀 Installation & Nutzung
```
git clone [https://github.com/DEIN-GITHUB-NAME/lofi-atc-mixer.git](https://github.com/DEIN-GITHUB-NAME/lofi-atc-mixer.git)
cd lofi-atc-mixer
chmod +x lofi-atc.sh
./lofi-atc.sh
