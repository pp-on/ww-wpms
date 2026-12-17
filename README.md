# Webwerk WordPress Management Suite v2.0

**🇩🇪 Deutsch** · [🇬🇧 English](README.en.md)

Eine Sammlung von Bash-Skripten zur automatisierten **Installation, Aktualisierung
und Verwaltung** vieler WordPress-Seiten — mit Fokus auf **Barrierefreiheit** für
Web-Agenturen und Entwickler:innen.

> Dies ist die kompakte deutsche Übersicht. Die **vollständige Referenz** (alle
> Optionen, Beispiele, Architektur) steht auf Englisch: **[README.en.md](README.en.md)**.

---

## Funktionen

- **Multi-Mode-Installation**: lokal (mit Git-Repo), bare (nur WordPress) oder DDEV
- **Sammel-Updates**: Core, Plugins und Themes über viele Seiten hinweg
- **Git-Integration**: Klonen und Synchronisieren von `wp-content`-Repos, Commit/Push,
  Branch-Verwaltung je Seite (`install -B`, `get branch`, `set branch NAME|all|rename|merge`)
- **Lizenzverwaltung**: ACF Pro, WP Migrate DB Pro, Akeeba
- **Nur-Lesen-Abfragen** (`get`) und **Diagnose** (`doctor`) getrennt von Änderungen (`set`)
- **Barrierefreiheit**: das Leitthema der gesamten Suite

## Voraussetzungen

Bash 4+, WP-CLI, MySQL/MariaDB, PHP 7.4+, Git. Optional: DDEV/Docker.
Läuft unter Linux, WSL2 und macOS.

## Installation

```bash
git clone https://github.com/webwerk/ww-wpms.git
cd ww-wpms
./install.sh             # Link nach ~/.local/bin/ww + Shell-Completions (kein sudo)
ww doctor                # Einrichtung prüfen
```

Completions für **fish**, **bash** und **zsh** liegen in `completions/` und werden
von `install.sh` automatisch eingerichtet.

Der Befehl heißt jetzt **`ww`**. Der alte Name `webwerk` bleibt als Alias
(Symlink) erhalten, alte Skripte und Gewohnheiten funktionieren also weiter.

## Konfiguration

Zwei Dateien:

- **`.env`** — Datenbank, WordPress, Git, lokale URL-Basis (`cp env.example .env`)
- **`~/.keys`** — Lizenzschlüssel, außerhalb des Repos (`cp keys.example ~/.keys && chmod 600 ~/.keys`)

### Git-Profile

Ein Profil benennt ein Git-Konto: **Profilname, Git-Benutzer/Organisation, Host,
Protokoll**. Profile sind die einzige Quelle für Klon-URLs — kein Git-Konto ist
irgendwo fest eingebaut.

```bash
ww get profiles              # auflisten
ww set profile add           # fragt nach Name, Benutzer, Host, Protokoll
ww set profile edit NAME     # ändern (aktuelle Werte als Vorgabe)
ww set profile rm NAME       # entfernen
ww set profile default NAME  # gilt, wenn install ohne -G läuft
```

Gespeichert wird in der genutzten `.env` (Projekt-`.env`, sonst `~/.env`) als
`GIT_PROFILE_<name>="USER HOST PROTO"` — also außerhalb dieses Repos. Wer
ww-wpms klont, bekommt keine Konten mit.

Bei `ssh` ist der Host üblicherweise ein `Host`-Alias aus `~/.ssh/config`, wo
Hostname und Schlüssel stehen:

| Profil | ergibt |
|---|---|
| `"ojnickel privat ssh"` | `privat:ojnickel/<verzeichnis>.git` |
| `"ojnickel github.com https"` | `https://github.com/ojnickel/<verzeichnis>.git` |

Auswahl pro Installation mit `-G NAME`, ohne `-G` gilt das Standardprofil:

```bash
ww install -G privat
```

**Noch kein Profil?** Die Installation fragt die vier Werte ab und schreibt das
Profil vor dem Klonen nach `~/.env`; das erste Profil wird automatisch zum
Standard. Es gibt keinen eingebauten Ersatz-Account: Wenn kein Profil ermittelt
werden kann, bricht der Lauf ab, statt aus einem fremden Konto zu klonen. Ein
unbekannter `-G`-Name ist ein Fehler und listet die bekannten Profile auf.

Genauso wenig ist die lokale URL-Basis fest eingebaut: Ist `LOCAL_URL_BASE`
nicht gesetzt (und fehlen `-b`/`-u`), fragt die Installation einmal danach und
schreibt den Wert in die `.env`.

**Bestehende Datenbank:** Enthält die Ziel-Datenbank schon Tabellen (Neuinstallation,
oder zwei Verzeichnisse wie `my-site`/`my_site` ergeben denselben DB-Namen), fragt
`install`, bevor es sie leert — ohne Terminal bricht es ab. Mit `-N NAME` einen anderen
DB-Namen wählen (nur Buchstaben, Ziffern, `_`).

`install -r URL` umgeht Profile für einen einzelnen Klon. `-g`/`--git-user` und
`-p`/`--git-protocol` gibt es nicht mehr — diese Werte stehen im Profil.

## Befehlsgrammatik

Verb-zuerst: `ww VERB [MODUS] [WAS] [OPTIONEN]`

- **VERB** = `install | update | set | get | remove | doctor`
- **MODUS** = `local (Standard) | bare | ddev | docker` — `ddev`/`docker` sind reine Modus-Wörter
  (`install ddev`, `update docker`, …), keine eigenen Verben. `docker` nutzt `weser project`
  aus dem webserver-Repo (nginx + PHP-FPM + MariaDB + Redis hinter Traefik, `https://<dir>.localhost`);
  `weser` muss im PATH liegen oder per `WESER=/pfad/zu/weser` gesetzt sein
- Verben und Modi akzeptieren eindeutige Abkürzungen:
  `i`→install, `u`→update, `s`→set, `g`→get, `r`→remove, `doc`→doctor;
  `l`→local, `b`→bare, `dd`→ddev, `do`→docker (`d` allein ist mehrdeutig)
- `ww help`, `ww <verb> help` und z. B. `ww get themes help` gehen überall

### Aufteilung nach Aufgabe

| Verb | Aufgabe |
|------|---------|
| **install** | neue Seite anlegen (local/bare/ddev) |
| **update** | Core/Plugins/Themes aktualisieren |
| **get** | **nur lesen**: Bestand/Status abfragen |
| **set** | Seiten **ändern** (Plugin, Theme, Config, Git, Benutzer …) |
| **doctor** | **Diagnose**: `config` (das Tool) oder `sites` (Seiten-Gesundheit) |
| **remove** | Seite löschen (destruktiv) |

## Häufige Befehle

```bash
# Installation (local ist Standard)
ww install --wp-title="Barrierefreie Website"
ww install ddev                      # im DDEV-Container
ww install docker                    # weser-Docker-Projekt (webserver-Repo)
ww install -A -G arbeit              # Batch: in jedes leere Unterverzeichnis
ww install -G arbeit -B              # alle Branches lokal anlegen, nicht nur main

# Updates
ww update -a                         # alle Seiten, Pause nach jeder (x = Abbruch)
ww update -A                         # alle Seiten, ohne Pause/Rückfragen (= -ay)
ww update plugins -A                 # nur Plugins
ww update -ASp                       # ein Sammel-Commit + Push (nur mit -p)

# Lesen (ändert nichts)
ww get brief                         # kurzer Überblick je Seite
ww get brief --outdated              # nur Seiten mit verfügbaren Updates
ww get plugins                       # Plugin-Liste je Seite
ww get branch                        # Branches je wp-content-Repo (-l lokal / -r remote);
                                     # holt vorher die Remote-Refs, zeigt also auch
                                     # Branches, die nach dem Klonen entstanden sind
ww get status -a                     # ausführlich, Seite für Seite (Pause dazwischen)

# Ändern
ww set -s meineseite config debug on # Debug-Modus einschalten
ww set plugin update all             # Plugins aktualisieren
ww set branch live                   # ein Befehl: fetch + anlegen (folgt origin/live,
                                     # wenn dort vorhanden) + hinwechseln + push -u origin
ww set branch live no-push           # dasselbe, aber nur lokal
ww set branch all                    # alle Remote-Branches lokal anlegen (kein Wechsel)
ww set branch rename relaunch        # aktuellen Branch umbenennen + neuen Namen pushen

# Diagnose
ww doctor                            # = doctor config: Tool-Einrichtung prüfen
ww doctor sites                      # je Seite OK/ERR (installiert? DB erreichbar?)

# Löschen (destruktiv)
ww remove -s meineseite
```

### Seitenauswahl (`-s`)

- `-s name1,name2` — direkt bestimmte Seiten wählen
- **`-s` ohne Wert** — listet die Seiten **nummeriert** auf; Auswahl per **Name oder
  Nummer** (`GMU,SBZ` oder `1,5`). Funktioniert bei `update`/`set`/`get`/`doctor sites`/`remove`
- `-a` alle Seiten (mit Pause dazwischen), `-A` alle ohne Pause

Die volle Optionsliste je Befehl: `ww <verb> -h` — oder die
**[englische Referenz](README.en.md)**.

### Branch-Workflow

`wp-content` ist je Seite ein Git-Repo. Die Branch-Befehle liegen bewusst unter
drei Verben: `install` richtet ein, `get` zeigt den Stand, `set` ändert ihn.

```bash
# 1. Installieren — gleich alle Branches lokal anlegen. Ein normaler Klon legt
#    nur den Default-Branch lokal an; live/staging gäbe es nur als origin/*.
ww install -G arbeit -B

# 2. Ansehen — holt vorher von origin, zeigt also auch Branches, die nach dem
#    Klonen entstanden sind. Legt selbst nichts an.
ww get branch -s meineseite

# 3. Auf einem Branch arbeiten — ein Befehl: fetch + anlegen + hinwechseln
#    + push -u origin
ww set -s meineseite branch live             # bei origin vorhanden -> folgt origin/live
ww set -s meineseite branch relaunch         # neuer Name -> vom aktuellen Branch
ww set -s meineseite branch relaunch no-push # dasselbe, aber nur lokal

# 4. Den Rest nachholen (ohne -B installiert oder neue Branches bei origin):
#    kein Wechsel, kein Push — du bleibst, wo du bist.
ww set -s meineseite branch all

# 5. Umbenennen — ein Name: der Branch, auf dem die Seite gerade steht;
#    zwei Namen: alt neu. Der neue Name wird gepusht (-u origin).
ww set -s meineseite branch rename relaunch          # aktueller -> relaunch
ww set -s meineseite branch rename staging preview   # staging -> preview
ww set -s meineseite branch rename staging preview no-push  # nur lokal

# 6. Zusammenführen — pusht nie, du prüfst und pushst selbst.
ww set -s meineseite branch merge            # aktueller -> live (Standardziel)
ww set -A branch merge staging               # …über alle Seiten
```

Sicherheitsnetze bei vielen Seiten gleichzeitig:

- **`set branch NAME` pusht standardmäßig** — mit `-A`/`-a` also auf *jeder*
  gewählten Seite. `no-push` hält es lokal; ein fehlgeschlagener Push verliert
  nichts, der Branch wird trotzdem angelegt und ausgecheckt.
- **`merge` pusht nie** und lässt kein Repo halbfertig: verschmutzter
  Arbeitsbaum, detached HEAD oder fehlendes Ziel werden übersprungen, Konflikte
  abgebrochen, danach wird zurückgewechselt.
- **`rename` löscht nichts bei origin.** Der neue Name wird gepusht, `origin/ALT`
  bleibt stehen — das Löschen eines Remote-Branches ist unumkehrbar und bricht
  fremde Klone; der Befehl dafür wird nur ausgegeben. Seiten ohne `ALT` oder mit
  bereits vorhandenem `NEU` werden übersprungen.
- **`get branch` ändert nichts** — der Fetch berührt nur `refs/remotes`.
- **`add` ist optional** (`branch add live` = `branch live`), aber bei mehreren
  Namen nötig — so wird ein vertipptes `merge` abgelehnt statt Branches mit dem
  Tippfehler anzulegen und zu pushen. Das gilt genauso für `all` und `rename`:
  einen Branch, der wirklich so heißt, legst du mit `branch add rename` an.

## Ausgabe & Barrierefreiheit

`update` zeigt je Seite eine aufgeräumte Zusammenfassung. Anzeige-Modi:
`-q` (eine Statuszeile je Seite mit Prozent), `-v` (ausführlich + Live-Ausgabe von
WP-CLI), `-B` (kompakt). Kurze, eindeutige Befehle und wenige Tastenanschläge sind
hier bewusst gewählt — das erleichtert die Bedienung erheblich.

## Lizenz

MIT.

---

**Webwerk** – WordPress für alle zugänglich machen. ♿✨

Entwickelt bei **[Pfennigparade webwerk](https://www.pfennigparade.de/webwerk)** —
dem Medienservice der Pfennigparade, der barrierefreie Websites und digitale Inhalte
erstellt; Menschen mit Körperbehinderung übernehmen Konzeption, Design, Programmierung
und Redaktion.
