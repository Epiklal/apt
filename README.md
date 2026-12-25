# Epiklal apt

Eine gemeinsame apt-Paketquelle für alle Projekte von Epiklal – Debian, Ubuntu, Linux Mint, Kubuntu.

| Paket | Projekt |
|---|---|
| `splitplay` | [splitplay-online](https://github.com/Epiklal/splitplay-online) – lokale Splitscreen-Spiele online spielen |
| `lintask` | [lintask](https://github.com/Epiklal/lintask) – Task-Manager für Linux |
| `multitheme` | [multitheme](https://github.com/Epiklal/multitheme) – mehrere KDE-Plasma-Desktops umschalten (Plasma 6) |
| `jellyfin-client-lite` | [jellyfin-client-lite](https://github.com/Epiklal/jellyfin-client-lite) – Musik-Player für Jellyfin |
| `keytrid` | [keytrid](https://github.com/Epiklal/keytrid) – Mäuse, Tastaturen, Headsets und Lenkräder von Logitech einstellen |

## Einrichten (einmal)

```bash
curl -fsSL https://epiklal.github.io/apt/epiklal-archive-keyring.gpg | sudo tee /usr/share/keyrings/epiklal-archive-keyring.gpg >/dev/null
```
```bash
curl -fsSL https://epiklal.github.io/apt/epiklal.sources | sudo tee /etc/apt/sources.list.d/epiklal.sources >/dev/null
```
```bash
sudo apt update
```

## Installieren

```bash
sudo apt install splitplay lintask multitheme jellyfin-client-lite keytrid
```

Updates kommen danach mit `sudo apt upgrade` (oder über Discover).

## Wie es funktioniert

Jedes Projekt hängt bei einer neuen Version sein `.deb` an das GitHub-Release.
[Ein Workflow](.github/workflows/sync.yml) holt stündlich die `.deb`-Dateien der neuesten Releases aller Projekte aus
[projects.txt](projects.txt), baut daraus die Paketquelle, signiert sie und veröffentlicht sie auf GitHub Pages.

- Sofort aktualisieren: `gh workflow run sync.yml --repo Epiklal/apt`
- Neues Projekt: Zeile in `projects.txt` ergänzen (das Release muss ein `.deb` enthalten).
- Signiert wird mit dem Secret `APT_SIGNING_KEY`; der öffentliche Schlüssel ist `epiklal-archive-keyring.gpg`.
