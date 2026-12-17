# Webwerk WordPress Management Suite v2.0

[🇩🇪 Deutsch](README.md) · **🇬🇧 English**

A comprehensive WordPress management suite focused on **Barrierefreiheit** (Accessibility) for web agencies and developers.

## 📋 Table of Contents

- [Features](#-features)
- [System Requirements](#-system-requirements)
- [Installation](#-installation)
- [Shell Completions](#shell-completions)
- [Quick Start](#-quick-start)
- [Project Structure](#-project-structure)
- [Configuration](#-configuration)
- [Installation Modes](#-installation-modes)
- [Command Reference](#-command-reference)
- [Architecture](#-architecture)
- [Security Features](#-security-features)
- [Accessibility Focus](#-accessibility-barrierefreiheit-focus)
- [DDEV Integration](#-ddev-integration)
- [Advanced Configuration](#-advanced-configuration)
- [Logging](#-logging)
- [Troubleshooting](#-troubleshooting)
- [Contributing](#-contributing)
- [License](#-license)
- [Support](#-support)

## ✨ Features

- **Multi-Mode Installation**: Local, bare, and DDEV containerized installations
- **Automated Updates**: Batch update WordPress core, themes, and plugins across multiple sites
- **License Management**: Secure handling of ACF Pro, WP Migrate DB Pro, and Akeeba licenses
- **Git Integration**: Automatic repository cloning and synchronization, plus per-site branch handling (`install -B`, `get branch`, `set branch NAME|all|rename|merge`)
- **Environment Detection**: Automatic detection of WSL2, DDEV, Docker, and Git Bash environments
- **Debug Management**: Easy toggle of WordPress debug modes
- **User Management**: Create and manage WordPress admin users
- **Plugin Management**: Install, copy, update, (de)activate, and remove plugins across sites (`set plugin …`)
- **Site Config**: View/change per-site license status, git remote, and home/siteurl (`set site …`)
- **Read-only Queries**: Inspect plugins/themes/core/status/URLs and run DB reads without changes (`ww get …`)
- **Security Hardening**: Automated file permissions and database security
- **Comprehensive Logging**: Detailed operation logs with timestamps
- **Accessibility Focus**: Built-in support for WCAG compliance and German localization

## 🖥️ System Requirements

### Required
- **Bash**: Version 4.0 or higher
- **WP-CLI**: Latest version recommended
- **MySQL/MariaDB**: 5.7+ or 10.0+
- **PHP**: 7.4+ (8.0+ recommended)
- **Git**: For repository cloning

### Optional
- **DDEV**: For containerized development (v1.19+)
- **Docker**: If using DDEV mode
- **Composer**: For PHP dependency management

### Supported Environments
- Linux (Ubuntu, Debian, CentOS, Fedora)
- WSL2 (Windows Subsystem for Linux)
- macOS
- Git Bash on Windows (limited support)

## 📦 Installation

### System-Wide Installation

Install `ww` to make it available system-wide:

```bash
# Clone the repository
cd ~/git
git clone https://github.com/webwerk/ww-wpms.git
cd ww-wpms

# Run the installation script
sudo ./install.sh

# Verify installation
ww --version
ww doctor
```

The installation script will:
1. Copy `ww` to `/usr/local/bin/`
2. Create symlinks for the scripts directory
3. Set proper execution permissions
4. Verify WP-CLI installation

### Manual Installation

If you prefer not to install system-wide:

```bash
# Clone the repository
git clone https://github.com/webwerk/ww-wpms.git
cd ww-wpms

# Make scripts executable
chmod +x ww
chmod +x scripts/**/*.sh

# Use the local ww script
./ww doctor
```

### Shell Completions

Completion files for fish, bash, and zsh are in `completions/`. Running `./install.sh` installs them automatically. To install manually:

**Fish:**
```bash
cp completions/ww.fish ~/.config/fish/completions/
```

**Bash** (add to `~/.bashrc`):
```bash
mkdir -p ~/.bash_completion.d
cp completions/ww.bash ~/.bash_completion.d/
echo 'for f in ~/.bash_completion.d/*.bash; do source "$f"; done' >> ~/.bashrc
```

**Zsh** (add to `~/.zshrc` before `compinit`):
```bash
mkdir -p ~/.local/share/zsh/completions
cp completions/_ww ~/.local/share/zsh/completions/
echo 'fpath=(~/.local/share/zsh/completions $fpath)' >> ~/.zshrc
# then restart shell or run:
autoload -Uz compinit && compinit
```

Completions cover all subcommands, targets (`core`, `plugins`, `plugin`, `themes`, `theme`), and flags.

### Update Existing Installation

To update an already installed ww:

```bash
# Navigate to the repository
cd ~/git/ww-wpms

# Pull latest changes
git pull

# Reinstall system-wide
sudo ./install.sh
```

## 🚀 Quick Start

### 1. Setup Configuration Files

**Copy the .env template:**
```bash
cp env.example .env
# Edit .env with your preferred settings
```

**Create license keys file:**
```bash
cp keys.example ~/.keys
chmod 600 ~/.keys
# Edit ~/.keys with your actual license keys
```

### 2. Basic Usage

```bash
# Install new WordPress site (local mode is default)
ww install --wp-title="My Accessible Site"

# Install with DDEV
ww install ddev

# Modify DDEV site
ww set ddev -S

# Update every WordPress site in the dir (pause between each)
ww update -a

# Same, no prompts at all
ww update -A

# Manage existing sites
ww set -s mysite -x on

# Check system status
ww doctor

# Get help for any subcommand
ww update -h
ww set -h
ww install -h
```

## 📁 Project Structure

```
ww-wpms/
├── ww                               # Main dispatcher script (alias: webwerk)
├── .env                            # Configuration (copy from env.example)
├── env.example                    # Configuration template
├── keys.example                    # License keys template
├── README.md                       # German overview (default)
├── README.en.md                    # This file (full English reference)
├── completions/
│   ├── ww.fish                    # Fish shell completions
│   ├── ww.bash                    # Bash completions
│   └── _ww                        # Zsh completions
└── scripts/
    ├── install/
    │   ├── wplocalinstall.sh      # WordPress installation
    ├── update/
    │   └── wpupdate.sh           # Update management
    ├── set/
    │   └── wpset.sh              # Site modification (writes)
    ├── get/
    │   └── wpget.sh              # Read-only retrieval/query
    └── utils/
        └── wphelpfunctions.sh    # Shared helper functions
```

## ⚙️ Configuration

### Main Configuration (.env)

All default values are stored in `.env`. Key settings:

```bash
# Database
DB_HOST=localhost
DB_USER=wordpress
DB_PASSWORD=your_secure_password

# WordPress
WP_ADMIN_USER=admin
WP_ADMIN_EMAIL=your@email.com
WP_LOCALE=de_DE

# Git profiles — the only source of clone URLs
GIT_PROFILE_arbeit="pfennigparade arbeit ssh"   # USER HOST PROTO
GIT_PROFILE_privat="ojnickel privat ssh"
GIT_PROFILE=arbeit                              # used when -G is not given

# Development
# Base URL for local installs — WordPress siteurl will be: LOCAL_URL_BASE/<dirname>
# Must match an existing nginx/apache vhost with PHP-FPM support.
LOCAL_URL_BASE=netcup.local   # unset -> install asks once and saves it here
DISABLE_SEARCH_INDEXING=true
```

### Git profiles

A profile names a git account: **profile name, git user/organisation, host,
protocol**. It is the only source of clone URLs — no git account is hardcoded
anywhere in the suite.

```bash
ww get profiles              # list them
ww set profile add           # asks for name, user, host, protocol
ww set profile edit NAME     # change it (current values offered)
ww set profile rm NAME       # remove it
ww set profile default NAME  # use it when install runs without -G
```

```
PROFILE          GIT USER                 HOST                 PROTO
-------          --------                 ----                 -----
arbeit *         pfennigparade            arbeit               ssh
privat           ojnickel                 privat               ssh

* default (GIT_PROFILE=arbeit), used when -G is not given
```

Profiles are stored in the `.env` in use (project `.env`, else `~/.env`) as
`GIT_PROFILE_<name>="USER HOST PROTO"`, so they are yours and are **not** part of
this repository — cloning ww-wpms gives you no accounts.

With `ssh`, the host is normally a `Host` alias from `~/.ssh/config`, which is
where the real hostname and the key live:

```
Host privat
    HostName github.com
    User git
    IdentityFile ~/.ssh/privat
```

| profile | builds |
|---|---|
| `"ojnickel privat ssh"` | `privat:ojnickel/<dirname>.git` |
| `"ojnickel github.com https"` | `https://github.com/ojnickel/<dirname>.git` |

Pick one per install with `-G NAME`; without `-G` the default is used:

```bash
ww install -G privat
```

**No profiles yet?** The install asks for the four values and writes the profile
to `~/.env` before cloning — the first one added also becomes the default. There
is no built-in fallback account, so a run that cannot resolve a profile stops
instead of cloning from a stranger's org. An unknown `-G` name is an error that
lists the known profiles.

`install -r URL` bypasses profiles for a one-off clone. `-g`/`--git-user` and
`-p`/`--git-protocol` are gone — those values live in the profile now.

### License Keys (~/.keys)

**Keep this file private and out of version control!**

```bash
# Plugin licenses
ACF_PRO_LICENSE=your_acf_license
WPMDB_LICENCE=your_migrate_db_license
AKEEBA_DOWNLOAD_ID=your_akeeba_id
```

## 🎯 Installation Modes

### Local Installation
Complete WordPress setup with repository cloning (the default mode):
```bash
ww install --wp-title="Accessible Website"
# or explicitly:
ww install local --wp-title="Accessible Website"
```

Features:
- ✅ WordPress core download
- ✅ Database creation
- ✅ Admin user setup
- ✅ Repository cloning into `wp-content` (`.git` kept — stays a working clone)
- ✅ Plugin activation
- ✅ License key setup
- ✅ .htaccess configuration
- ✅ Search engine indexing disabled
- ✅ File permissions setup
- ✅ Single-line progress bar (default on a terminal; `-v`/`--verbose` for full log)

### Bare Installation
WordPress without repository:
```bash
ww install bare --wp-title="Simple Site"
```

Features:
- ✅ WordPress core download
- ✅ Database creation
- ✅ Admin user setup
- ✅ .htaccess configuration
- ❌ No repository cloning
- ❌ No plugin setup

### DDEV Installation
Containerized development with DDEV:
```bash
ww install ddev --wp-title="DDEV Site"
```

Features:
- ✅ DDEV container setup
- ✅ WordPress installation in container
- ✅ Database in container
- ✅ Repository cloning
- ✅ Plugin activation
- ✅ Accessible via `http://sitename.localhost` (no DNS, no Windows admin)

## 🛠️ Command Reference

### Command Grammar

```
ww VERB [MODE] [WHAT] [OPTIONS]
  VERB = install | update | get | set | remove | doctor
  MODE = local (default) | bare | ddev | docker   (mode words, not verbs)
  WHAT = the verb's object/scope, where it has one:
           get    plugins | themes | core | status | brief | git | branch | url | db
           update plugins | plugin <name> | themes | theme <name> | core
           set    theme [webwerk|NAME|NUM]
                  plugin <install|copy|update|activate|deactivate|remove> [NAME]
                  site   <license|remote|url> [show|set|add …]
                  config <debug|errors|indexing|https|htaccess> [on|off|…]
                  branch <NAME|all|merge [NAME]>
                                               # NAME: fetch + create (tracking
                                               #   origin/NAME if origin has it) +
                                               #   switch + push -u origin;
                                               #   'no-push' keeps it local
                                               # all: every remote branch, no
                                               #   checkout, no push
                                               # merge: current → NAME (default live)
                                               # ('add' is optional: branch add NAME)
                  user   [add NAME [--role R] [--pass P] [--email E]]
           doctor config (tool setup) | sites (per-site health)

# Verbs and modes accept any unambiguous abbreviation:
#   i->install  u->update  s->set  g->get  r->remove  doc->doctor
#   l->local    b->bare     dd->ddev    do->docker   ('d' alone is ambiguous)
# (the old 'full'/'minimal'/'wp' names are gone; use local/bare)

# Any command also takes 'help': ww help, ww <verb> help,
# and per-target/-WHAT: ww get themes help, ww set site help
```

### Installation Commands

```bash
# Local install (default)
ww install --wp-title="My Site"
ww install local --wp-title="My Site"

# Bare install (no repo, no plugins)
ww install bare --wp-title="Simple Site"

# DDEV install
ww install ddev --wp-title="DDEV Site"
ww install ddev -G arbeit          # with the 'arbeit' git profile
ww install ddev                    # http://<dir>.localhost, no DNS, no Windows admin

# Docker install via 'weser project' (webserver repo: nginx + PHP-FPM + MariaDB + Redis
# behind Traefik, https://<dir>.localhost with mkcert). Needs weser on PATH or WESER=/path/to/weser.
ww install docker
ww get docker status
ww update docker
ww remove docker -y                # containers + DB volume; site files stay

# Batch: install into every empty subdirectory of the current dir
# (dir name = site/repo name; non-empty dirs are skipped, never overwritten)
cd ~/www/repos/netcup
ww install -A -G arbeit            # all empty subdirs, non-interactive
ww install -a -G arbeit            # prompt y/n/x per subdir

# Custom database settings (long form or short aliases)
ww install --db-host=127.0.0.1 --db-user=custom --db-password=secret
ww install -H 127.0.0.1 -U custom -P secret

# Short aliases also exist for the other options, e.g.
ww install -t "My Site" -u https://example.test -w /usr/local/bin/wp -d /path/to/dir

# Repository cloning via git profile (see "Git profiles" above)
ww install -G arbeit               # -> arbeit:pfennigparade/<dirname>.git
ww install -G privat               # -> privat:ojnickel/<dirname>.git
ww install                         # -> the default profile (GIT_PROFILE)
ww install -r privat:me/site.git   # -r bypasses profiles entirely

# Override base URL (WordPress siteurl = <base>/<dirname>)
ww install -G arbeit -b netcup.local

# Activate the site theme after cloning
ww install -G arbeit -T               # auto-detect the theme
ww install -G arbeit --theme=webwerk  # activate a specific theme

# Make every branch of the repo local, not just the default one
ww install -G arbeit -B               # = --all-branches

# Show the full install log instead of the progress bar
ww install -G arbeit -v
ww install -G arbeit --verbose

# Show help
ww install -h
```

When run in a terminal, `ww install` shows a single-line progress bar
(`[bar] xx% (n/11) | current activity`); errors and warnings break out on their
own line. Use `-v`/`--verbose` (or `--debug`) for the full log. When the output is
piped or redirected, the full log is used automatically. The cloned `wp-content`
keeps its `.git`, so it stays a working git clone (use `ww get remote` to inspect).

`-A`/`-a` run a **batch install** over the immediate subdirectories of the current
directory: each empty subdir is installed (its name becomes the site/repo name),
non-empty subdirs are skipped with a warning so existing installs are never
overwritten. `-A` is non-interactive; `-a` prompts `y`/`n`/`x` per directory.

`-T`/`--theme` activates the site theme after the repo is cloned. With no value it
**auto-detects**, trying these names in order and activating the first one installed:
the agency theme `webwerk`, then the install dir name, then the dir name with a
trailing `-suffix` stripped (e.g. `acme-relaunch` → `acme`). Pass `--theme=NAME` to
activate a specific theme instead. If nothing matches and the install is interactive
(not a batch install), it lists the installed themes and prompts you to pick one by
number or name (Enter skips). A miss only warns; it never fails the install.

`-B`/`--all-branches` makes **every** branch of the cloned repo local. A plain
`git clone` fetches all branches but only creates a local branch for the default
one, so `live`, `staging`, … would exist as `origin/*` only; with `-B` each gets a
local tracking branch (the checkout stays on the default branch). Branches that
appear later, or sites installed without `-B`, are handled by
`ww set branch all`.

Most long install options also have short aliases: `-H`/`-U`/`-P`/`-N` (database),
`-u` `--wp-url`, `-t` `--wp-title`, `-e` `--wp-admin-email`, `-r` `--repo-url`,
`-w` `--wp-cli`, `-d` `--target-dir`, `-X` `--production`, `-m` `--multisite`,
`-s` `--subdomains`, `-T` `--theme`,
`-B` `--all-branches` (plus existing `-b`, `-G` `--git-profile`, `-n`, `-v`). The admin options have no single-letter short (since `-a`/`-A` are batch),
but accept the shorter aliases `--wpu` (user), `--wpp` (pass), `--wpe` (email).

### Update Commands

Default updates core + plugins + themes. Short alias: `ww u`. Combined short flags supported (e.g. `-ASp`).

```bash
# No selection: discover every site in the base dir and ask y/n/x before each
# (y = update, n = skip, x = abort), under a '== [N/total] site ==' header
ww update

# Update every site, pausing after each (any key = next, x = exit)
ww update -a          # --all / --all-sites are aliases

# Update every site, no pause and no prompts (fully automatic)
ww update -A          # same as -ay

# List every site numbered, then update the ones you pick (e.g. 1,2,4,11),
# pausing after each
ww update -l

# Batch: all sites, no pause, compact output
ww update -B

# Quiet: one status line per site, updated in place — [1/35] alpha (55%),
# where the percent is how far through that site's steps. Rest goes to the log
ww update -q

# Verbose: the detailed per-section output plus wp's own messages (downloads,
# update steps), streamed under a pinned [1/35] [####----] alpha · core (55%) bar
ww update -v

# Update specific target only (-A already runs unattended, no need for -y)
ww update core -A            # core only
ww update plugins -A         # all plugins
ww update plugin woocommerce -A  # one plugin
ww update themes -A          # all themes
ww update theme twentyfour -A    # one theme

# Update specific sites
ww update -s site1,site2

# Patch-level only (e.g. 8.1.1 → 8.1.2)
ww update -Am

# Skip core update
ww update -Ac

# Git commits in wp-content: -g = one commit per plugin, -S/--sum = one
# summary commit covering all plugins AND themes for the site
ww update -Ag                # a commit per plugin
ww update -AS                # single summary commit

# Push happens ONLY with -p — there is no push prompt. Without -p the run
# commits locally and prints a quiet "· not pushed (use -p)" hint.
ww update -AS                # commit only, not pushed
ww update -ASp               # commit + push
ww update -AP                # push selected sites, no update (-P = push-only)
ww update -s site1,site2 -P  # push specific sites

# Exclude specific plugins
ww update -A -x plugin1,plugin2

# Show all options
ww update -h
```

Output per site is a clean, aligned summary (wp-cli's own output goes to the
log file; add `-v`/`--verbose` to also stream it under each section, or `-q`/
`--quiet` for just a one-line-per-site progress indicator):

```
== [1/35] alpha ==
▸ core     up to date (6.4.1)
▸ repo     pulled
▸ plugins
    akismet      5.1 → 5.2
    woocommerce  8.3 → 8.4
▸ themes
    twentytwentyfour  1.0 → 1.1
  ✓ committed  8a21a27  update 2 plugins, 1 theme
  · not pushed (use -p)
```

With `-q` the whole run collapses to one line per site, rewritten in place; the
percent is how far through that site's steps (core → plugins → themes → commit):

```
[35/35] omega (100%)
```

With `-v` you get the summary above *plus* wp-cli's own output, streamed dim and
indented under each section, with the progress bar pinned underneath:

```
[1/35] [##########----------] alpha · core (50%)
    Downloading update from https://wordpress.org/wordpress-6.5.zip...
    Unpacking the update...
▸ core     updated 6.4.1 → 6.5
```

Display modes are mutually exclusive; when more than one is given the precedence
is `-B` (compact) > `-q`/`-v` > the default detailed view.

There are no per-item confirmation prompts: bare `update` asks once per site
(y/n/x), `-a` pauses between sites so you can review, and `-A`/`-ay`/`-B` run
unattended.

### Set Commands (writes)

`ww set …` is the write half of the read/write split — everything that
*changes* a site (config, plugins, themes, users, git). Read-only inspection lives
in `ww get`; health checks in `ww doctor`.

```bash
# Enable debug mode
./ww set --sites=mysite --enable-debug

# Add ACF Pro license
./ww set --sites=mysite --setup-acf-license

# Create new admin user
./ww set --sites=mysite --new-user --wp-user=newadmin --wp-password=securepass

# Copy plugins between sites
./ww set --copy-plugins=/path/to/plugin --sites=site1,site2

# Update repository
./ww set --sites=mysite --git-pull

# Force HTTPS on site
./ww set --sites=mysite --force-https

# Activate a theme (WHAT form). No arg lists & prompts; 'webwerk' activates the
# webwerk theme (skips if active, picks one if missing); NAME|NUM activates it.
./ww set --sites=mysite theme webwerk
./ww set --sites=mysite theme            # list & pick interactively
./ww set --sites=mysite theme astra      # activate a named theme
# -W abbreviates the word 'webwerk'; -T NUM|NAME also activates
./ww set --sites=mysite theme -W

# Plugin actions (WHAT form): install/copy/update wrap -i/-y/-u;
# activate/deactivate/remove are new (to list, use 'ww get plugins')
./ww set --sites=mysite plugin install wordpress-seo
./ww set --sites=mysite plugin update all
./ww set --sites=mysite plugin activate akismet
./ww set --sites=mysite plugin deactivate hello-dolly
./ww set --sites=mysite plugin remove hello-dolly
./ww set --sites=mysite plugin copy /path/to/plugin

# Site config: 'get' views, 'set site' changes — no overlap.
# (-s/-a/-A may appear anywhere; they're applied before the action)
./ww get license -s mysite                    # is ACF/WP-Migrate/Akeeba applied?
./ww get license --values -s mysite           # also reveal the configured keys
./ww set -s mysite site license acf           # apply a license (acf|wpmdb|akeeba|all)
./ww set -s mysite site remote                # show the wp-content git remote
./ww set -s mysite site remote URL            # set origin to that URL
./ww set -s mysite site remote profile arbeit # build the URL from a git profile
./ww set -s mysite site remote add backup URL # add a named remote
./ww set -s mysite site url                   # show home + siteurl
./ww set -s mysite site url home URL          # set home (or: siteurl | both)

# WordPress config toggles (WHAT form): view with no sub-action, change with a value
./ww set -s mysite config                     # show debug/indexing/https state
./ww set -s mysite config debug on            # WP_DEBUG on|off   (= -x)
./ww set -s mysite config errors show         # show|hide PHP errors (hide = -z)
./ww set -s mysite config indexing off        # search-engine indexing (off = -r)
./ww set -s mysite config https               # force HTTPS       (= -S)

# Git branches (WHAT form): 'branch NAME' is the whole "work on that branch here"
# sequence in one command — fetch (when NAME is not known yet), create the branch
# *tracking* origin/NAME if origin has it (its real commits) or from the current
# branch if it does not, switch to it, and push -u origin (which publishes a new
# branch and sets its upstream). The word 'no-push' keeps everything local.
# Since it pushes, 'branch NAME' with -A/-a publishes that branch on every selected
# site. 'branch all' brings in every remote branch that is not local yet, without
# checking anything out or pushing.
# The verb 'add' is optional ('branch add live' == 'branch live'); it is required
# for more than one name at once, so a mistyped 'merge' is refused instead of
# creating and pushing branches.
# 'branch merge [NAME]' merges the current branch into NAME (default: live),
# switches back afterwards and never pushes; dirty trees, detached HEADs and
# missing target branches are skipped, conflicting merges are aborted.
./ww get branch                               # LIST branches per site (-l/-r)
./ww set -s mysite branch staging             # fetch + create + switch + push -u origin
./ww set -s mysite branch staging no-push     # …the same, but keep it local
./ww set -s mysite branch all                 # every remote branch, no checkout, no push
./ww set -s mysite branch add a b             # several names at once (needs 'add')
./ww set -A   branch                           # pick from existing branches, then switch
./ww set -s mysite branch merge               # merge current -> live
./ww set -A branch merge staging              # merge current -> staging

# Users (WHAT form)
./ww set -s mysite user                       # list users per site
./ww set -s mysite user add jane --role editor --email jane@x.test
./ww set -s mysite user add bob               # role defaults to admin, random pass

# Select all sites without interactive prompts
./ww set -A --update all
```

> **Site health check** (`wp core is-installed` per site) moved to
> `ww doctor sites` — see the Doctor section below.

> **Read vs. write:** `set` is for *changing* sites. Read-only inspection
> (status, lists, URLs, db queries) lives in `ww get` — see below. The old
> `set` read flags (`-C`/`-B`/`-e`/`-O`/`-l`/`-g`) have been **removed**; use the
> `ww get` equivalents. (`set -T [NUM|NAME]` still lists/activates themes.)

### Get Commands (read-only)

`ww get <what>` retrieves information from sites without changing anything.
All targets accept `-s site1,site2` selection (default: every site under the base
dir). **Bare `-s`** (no value) lists the sites numbered and lets you pick by name
*or* number (`GMU,SBZ` or `1,5`) — this works for every verb that takes `-s`
(`update`/`set`/`get`/`doctor sites`/`remove`). Add `-a` to page through the sites
one at a time (pauses between each so you can read it; any key = next, `x` = quit);
`-A` is all sites with no pause (same as the default). The pause is skipped
automatically when the output is piped.

```bash
# List plugins / themes per site (--format table|csv|json|count|yaml)
./ww get plugins
./ww get themes -s acme --format json

# Core version (+ available update) per site
./ww get core

# Full per-site status (core + plugins + themes)
./ww get status

# Brief overview: core version + plugin/theme update counts
./ww get brief
./ww get brief --errors      # only broken sites
./ww get brief --outdated    # only sites with updates

# Remote URL(s) of each wp-content repo (add fetch/push to see just one)
./ww get remote

# List branches in each wp-content repo (both local + remote by default).
# The remote refs are refreshed first (git fetch --prune), so a branch created on
# origin after your clone is listed. That updates refs/remotes only — no local
# branch, no working tree, no site state changes. To *work on* one of those
# branches: ww set branch NAME (or 'set branch all' for every one of them).
./ww get branch
./ww get branch -l           # local branches only (never fetches)
./ww get branch -r           # remote branches only
./ww get branch --no-fetch   # skip the refresh (offline / faster)

# Site URLs (siteurl / home) per site
./ww get url

# Run a read query per site (warns, but proceeds, on non-SELECT statements)
./ww get db "SELECT post_title FROM wp_posts LIMIT 5" -s acme
```

### Branch Workflow

Each site's `wp-content` is a git repo, and the branch commands sit under three
different verbs on purpose: `install` sets a site up, `get` shows you where things
stand, `set` changes them. The everyday sequence:

```bash
# 1. INSTALL — make every branch local right away.
#    A plain clone only creates a local branch for the default one, so 'live',
#    'staging', … would exist as origin/* refs only.
ww install -G arbeit -B

# 2. GET — see what is actually there. Refreshes from origin first, so a branch
#    created after your clone shows up; it never creates anything locally.
ww get branch -s acme
ww get remote                   # remote URL(s)

# 3. SET — work on a branch. One command: fetch (if the name is unknown) +
#    create + switch + push -u origin.
ww set -s acme branch live              # origin has it -> tracks origin/live
ww set -s acme branch relaunch          # new name -> starts from current branch
ww set -s acme branch relaunch no-push  # …the same, but keep it local

# 4. Bring in the rest later — site installed without -B, or new branches
#    appeared on origin since. No checkout, no push: you stay where you are.
ww set -s acme branch all

# 5. Rename a branch. One name = the branch the site is currently on; two names
#    = old new. The new name is pushed (-u origin); origin/OLD is left in place.
ww set -s acme branch rename relaunch           # current -> relaunch
ww set -s acme branch rename staging preview    # staging -> preview
ww set -s acme branch rename staging preview no-push   # keep it local

# 6. Merge your work into the deploy branch. Never pushes — you review, then push.
ww set -s acme branch merge             # current -> live (the default target)
ww set -A branch merge staging          # …across every site
```

What keeps this safe when it runs across many sites at once:

- **`set branch NAME` pushes by default.** With `-A`/`-a` that publishes the branch
  on *every* selected site — add `no-push` when you only want it locally. A failed
  push never loses work: the branch is created and checked out either way.
- **`merge` never pushes** and never leaves a repo half-done: sites with a dirty
  tree, a detached HEAD or a missing target branch are skipped, conflicting merges
  are aborted, and it switches back to where you were afterwards.
- **`rename` deletes nothing on origin.** It pushes the new name and leaves
  `origin/OLD` standing — deleting a remote branch is irreversible and breaks other
  clones — printing the command in case you do want it gone. Sites without `OLD`,
  or that already have `NEW`, are skipped.
- **`get branch` changes nothing** — its fetch only updates `refs/remotes`.
- **The verb `add` is optional** (`branch add live` == `branch live`), but required
  for several names at once, so a mistyped `merge` is refused instead of creating
  and pushing branches named after the typo. The same goes for `all` and `rename`:
  a branch genuinely called that is created with `branch add rename`.

### Remove Commands (destructive)

`ww remove` drops the database **and** deletes the site files. `local` is the
default mode, so the mode word is optional. It only acts on real WordPress installs,
refuses protected paths (`/`, `$HOME`), and confirms per site unless `-A`/`-y`.

```bash
# Remove the WP site in the current dir (local is the default; prompts to confirm)
./ww remove
./ww remove local            # explicit, same as above

# Remove specific / all sites under the base dir
./ww remove -s acme          # the 'acme' site
./ww remove -A               # every WP site under the base dir, no prompt

# Remove the DDEV containers + configuration here
./ww remove ddev
```

## 🏗️ Architecture

### Core Components

The Webwerk WordPress Management Suite follows a modular architecture with clear separation of concerns:

#### Main Dispatcher (`ww`)
- Entry point for all operations
- Command routing and parsing
- Configuration loading and validation
- Environment detection
- Logging setup

#### Script Modules

**Installation Module** (`scripts/install/`)
- `wplocalinstall.sh`: Main WordPress installation engine
- Handles local, bare, and DDEV installation modes
- Repository cloning and plugin activation
- Database creation and WordPress configuration

**Update Module** (`scripts/update/`)
- `wpupdate.sh`: Update management system
- Batch update WordPress core, themes, and plugins
- Git integration for version control
- Backup creation before updates
- Rollback functionality

**Modification Module** (`scripts/set/`)
- `wpset.sh`: Site modification and management tools
- Debug mode toggling
- User creation and management
- License key setup
- Plugin copying and activation

**Utilities Module** (`scripts/utils/`)
- `wphelpfunctions.sh`: 850+ lines of shared functions
- Site discovery and WordPress detection
- Database operations
- Git integration
- File permission management
- Logging utilities

### Key Functions

**Site Discovery** (`wphelpfunctions.sh`)
```bash
searchwp()               # Find WordPress installations
process_sites()          # Process multiple sites in batch (interactive)
process_sites_all()      # Process all sites non-interactively (no prompts)
process_dirs()           # Process comma-separated site list
```

**Plugin Management**
```bash
wp_update()          # Update WordPress core and plugins
copy_plugins()       # Copy plugins between sites
install_plugins()    # Install and activate plugins
```

**License Management**
```bash
wp_setup_all_licenses()  # Setup all license keys
wp_key_acf_pro()         # Configure ACF Pro license
wp_key_migrate()         # Configure WP Migrate DB license
```

**User Management**
```bash
wp_new_user()        # Create new WordPress admin user
wp_rights()          # Set correct file permissions
```

**Debug Control**
```bash
wp_debug()           # Enable/disable debug mode (on/off)
wp_hide_errors()     # Suppress error display in wp-config.php
wp_force_https()     # Enforce HTTPS and update siteurl/home
```

**Git Integration**
```bash
update_repo()        # Pull latest changes in wp-content
git_wp()             # Git operations for WordPress (pull/log)
```

**SEO Management**
```bash
wp_block_se()        # Disable search engine indexing
wp_enable_se()       # Enable search engine indexing
```

### Configuration System

The suite uses a hierarchical configuration approach:

1. **Environment Variables**: Highest priority
2. **`.env` File**: Project-specific configuration
3. **`~/.keys` File**: Sensitive license keys
4. **Script Defaults**: Fallback values

Configuration is loaded in `ww:1` and propagated to all child scripts.

### Data Flow

```
User Command → ww (Dispatcher)
    ↓
Parse Arguments & Load Config
    ↓
Environment Detection (WSL/DDEV/Docker)
    ↓
Route to Appropriate Module
    ↓
Load Utility Functions (wphelpfunctions.sh)
    ↓
Execute Operations with Logging
    ↓
Return Status & Log Results
```

### Error Handling

- Exit on error (`set -e`)
- Undefined variable detection (`set -u`)
- Pipeline failure detection (`set -o pipefail`)
- Comprehensive error logging
- User-friendly error messages

### Logging System

All operations are logged with structured format:
```
[TIMESTAMP] [LEVEL] [FUNCTION] Message
```

Levels: `INFO`, `WARNING`, `ERROR`, `SUCCESS`, `DEBUG`

Logs are written to:
- `webwerk.log` - General operations
- `webwerk-install.log` - Installation-specific
- `webwerk-update.log` - Update operations

## 🔒 Security Features

### License Key Management
- License keys stored in `~/.keys` (outside repository)
- Automatic setup during installation
- Support for ACF Pro, WP Migrate DB Pro, Akeeba Backup

### Database Security
- Secure password generation
- Connection validation
- Proper user permissions

### File Permissions
- Automatic permission setting
- Web server user configuration
- Upload directory security

## ♿ Accessibility (Barrierefreiheit) Focus

This suite is designed for agencies focusing on web accessibility:

### Built-in Accessibility Features
- German locale by default (`de_DE`)
- WCAG compliance level configuration
- Accessibility plugin integration
- Screen reader friendly logging output

### Recommended Workflow
1. Install WordPress with accessibility theme
2. Clone repository with accessibility plugins
3. Configure WCAG compliance level
4. Test with accessibility tools

## 🐳 DDEV Integration

Full DDEV support for containerized development:

### DDEV Features
- Automatic project configuration
- Container-based database
- SSL certificates
- MailHog email testing
- XDebug integration

### DDEV Commands
```bash
# Install DDEV site
ww install ddev                        # standard install
ww install ddev -G arbeit             # with the 'arbeit' git profile
ww install ddev -W                    # also add entry to Windows hosts file

# Access site
open https://mysite.ddev.site

# Modify DDEV site (runs wp commands inside container)
ww set ddev -S                        # force HTTPS
ww set ddev -x on                    # enable debug mode
ww set ddev -f                       # setup ACF Pro license
ww set ddev -h                       # show all set options

# Update DDEV site plugins
ww update ddev                        # update all plugins (core by default)
ww update ddev -c                     # skip core, plugins only
ww update ddev -A                     # auto all, no prompts
ww update ddev -h                    # show all update options

# WP-CLI in container
ddev wp --info

# Database access
ddev mysql
```

## 🔧 Advanced Configuration

### Environment Detection
The suite automatically detects:
- WSL2 environments
- DDEV containers
- Docker environments
- Git Bash on Windows

### Custom Overrides
Add environment-specific settings to `.env`:

```bash
# WSL2 specific settings
if [[ "$(uname -a)" =~ WSL ]]; then
    DB_HOST=127.0.0.1
    LOCAL_URL_BASE=localhost/repos
fi

# Production overrides
if [[ "${ENVIRONMENT:-}" == "production" ]]; then
    WP_DEBUG_DEFAULT=false
    DISABLE_SEARCH_INDEXING=false
    FORCE_SSL=true
fi
```

## 📝 Logging

All operations are logged with timestamps:

```bash
# View recent logs
tail -f webwerk.log

# View installation logs
tail -f webwerk-install.log

# Search logs
grep "ERROR" webwerk.log
```

Log levels: `INFO`, `WARNING`, `ERROR`, `SUCCESS`

## 📚 Usage Examples

### Example 1: Setting Up a New Accessible Website

```bash
# 1. Install WordPress with full setup
ww install --wp-title="Accessible Company Website"

# 2. Enable debug mode for development
ww set -s accessible-company -x on

# 3. Setup license keys for premium plugins
ww set -s accessible-company -f

# 4. Create additional admin user
ww set -s accessible-company -n -U webmaster -P SecurePass123
```

### Example 2: Batch Update Multiple Sites

```bash
# Update all sites, pause between each to review output (core+plugins+themes)
ww update -a

# Same, no prompts (unattended)
ww update -A

# Update only plugins across all sites
ww update plugins -A

# Update one plugin across all sites
ww update plugin woocommerce -A

# Auto update all, one summary commit per site, review, then push separately
ww update -AS              # commits only (not pushed)
ww update -AP              # push when ready

# Commit and push in one go
ww update -ASp

# Patch-level only, exclude specific plugins
ww update -Am -x woocommerce,elementor
```

### Example 3: DDEV Development Workflow

```bash
# 1. Create DDEV site
ww install ddev --wp-title="Development Site"

# 2. Access the site
open https://development-site.ddev.site

# 3. Run WP-CLI commands in container
ddev wp plugin list
ddev wp theme list

# 4. Import database
ddev import-db --src=backup.sql.gz

# 5. Update site
ww update ddev -A
```

### Example 4: Repository Management

```bash
# Clone repository during installation via git profile
ww install -G arbeit --wp-title="Corporate Site"

# Update repository on existing site
ww set -s corporate-site -gl

# DDEV install with SSH host
ww install ddev -G arbeit
```

### Example 5: Plugin Management

```bash
# Copy plugin to multiple sites
ww set -y /path/to/custom-plugin -s site1,site2,site3

# Install and activate specific plugin
ww set -s mysite -i acf-pro
```

## 💡 Best Practices

### Configuration Management
1. **Always use `.env` file**: Don't hardcode configuration values
2. **Keep `.keys` secure**: Set permissions to `600` (owner read/write only)
3. **Use separate configs**: Different `.env` for development/production
4. **Version control**: Add `env.example` but exclude `.env`

### Security
1. **Strong passwords**: Use generated passwords for database and admin users
2. **Regular updates**: Schedule weekly update checks
3. **License keys**: Never commit license keys to version control
4. **File permissions**: Let ww handle permissions automatically
5. **Debug mode**: Disable debug mode in production environments

### Development Workflow
1. **Use DDEV locally**: Containerized environment for consistent development
2. **Version control**: Commit after major changes
3. **Test updates**: Test updates on staging before production
4. **Backup first**: Always backup before major operations
5. **Log review**: Check logs regularly for errors or warnings

### Multi-Site Management
1. **Batch operations**: Use `-A` (unattended) or `-a` (pause to review) for consistent updates
2. **Site naming**: Use consistent naming conventions
3. **Documentation**: Document custom configurations in site-specific notes
4. **Staging first**: Test on staging sites before applying to production

### Performance
1. **Exclude unnecessary plugins**: Use `--exclude-plugins` for site-specific needs
2. **Minor updates**: Use `--minor` flag for safer, incremental updates
3. **Git integration**: Use `-S` (one summary commit) or `-g` (per-plugin), add `-p` to push
4. **Cleanup**: Remove unused plugins and themes regularly

## 🔄 Automation

### Cron Jobs

Automate regular maintenance with cron:

```bash
# Edit crontab
crontab -e

# Update all sites weekly (Sunday 2 AM): unattended, summary commit + push
0 2 * * 0 /usr/local/bin/ww update -ASp >> /var/log/webwerk-cron.log 2>&1

# Daily backup at midnight
0 0 * * * /usr/local/bin/ww backup --all-sites >> /var/log/webwerk-backup.log 2>&1

# Weekly security scan (Monday 3 AM)
0 3 * * 1 /usr/local/bin/ww security-check --all-sites >> /var/log/webwerk-security.log 2>&1
```

### Systemd Timers

Alternative to cron using systemd:

```bash
# Create timer unit: /etc/systemd/system/webwerk-update.timer
[Unit]
Description=Weekly WordPress Update

[Timer]
OnCalendar=Sun 02:00
Persistent=true

[Install]
WantedBy=timers.target

# Create service unit: /etc/systemd/system/webwerk-update.service
[Unit]
Description=Webwerk WordPress Update

[Service]
Type=oneshot
ExecStart=/usr/local/bin/ww update -ASp
User=www-data

# Enable timer
sudo systemctl enable webwerk-update.timer
sudo systemctl start webwerk-update.timer
```

### CI/CD Integration

Integrate with GitHub Actions:

```yaml
name: WordPress Update
on:
  schedule:
    - cron: '0 2 * * 0'  # Weekly on Sunday
  workflow_dispatch:

jobs:
  update:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Install ww
        run: sudo ./install.sh
      - name: Update WordPress (summary commit + push per site)
        run: ww update -ASp
```

## 🚨 Troubleshooting

### Common Issues

**WP-CLI not found:**
```bash
# Update WP_CLI_PATH in .env
WP_CLI_PATH=/usr/local/bin/wp
```

**Database connection failed:**
```bash
# Check database settings in .env
DB_HOST=localhost
DB_USER=wordpress
DB_PASSWORD=your_password

# Test connection manually
mysql -h $DB_HOST -u $DB_USER -p$DB_PASSWORD -e "SELECT 1;"
```

**Repository clone failed:**
```bash
# Check repository URL and permissions
./ww install --repo-url=https://github.com/user/repo.git

# For private repos use an ssh profile (host = your ~/.ssh/config alias)
ww get profiles
ww set profile edit NAME
```

**License keys not working:**
```bash
# Verify ~/.keys file exists and has correct permissions
ls -la ~/.keys
chmod 600 ~/.keys

# Check license key format
cat ~/.keys
```

### Debug Mode
Enable debug output:
```bash
./ww debug --mode=local --wp-title="Debug Site"
```

### Doctor (diagnostics)
`ww doctor` runs health checks. Two scopes:
```bash
# Check webwerk's own setup (.env, ~/.keys, DB, WP-CLI, scripts). Default scope.
./ww doctor          # same as: ./ww doctor config

# Per-site health verdict: is each WordPress install actually working?
# (wp-content present, WordPress installed, DB reachable) -> OK / ERR per site
./ww doctor sites
./ww doctor sites -s site1,site2   # scope to specific sites
```
`doctor config` checks the **tool**; `doctor sites` checks the **sites** — distinct
from `get status`/`get brief`, which report site *inventory* rather than a pass/fail
health verdict.

## 🤝 Contributing

### Development Setup
1. Fork the repository
2. Create feature branch
3. Update relevant scripts
4. Test with different modes
5. Update documentation
6. Submit pull request

### Coding Standards
- Use `bash` strict mode (`set -euo pipefail`)
- Add comprehensive error handling
- Include logging for all operations
- Follow shell scripting best practices
- Document all functions

### Testing
Test all modes before submitting:
```bash
# Verify help works for all subcommands
ww -h
ww install -h
ww update -h
ww set -h
ww update ddev -h
ww set ddev -h

# Test all installation modes
ww install local --wp-title="Test Full"
ww install bare --wp-title="Test Minimal"
ww install ddev --wp-title="Test DDEV"

# Test update functionality
ww update -s testsite

# Test management features
ww set -s testsite -x on
```

## 📄 License

MIT License - see LICENSE file for details.

## 🆘 Support

- 📧 Email: support@webwerk.com
- 🐛 Issues: [GitHub Issues](https://github.com/webwerk/wordpress-tools/issues)
- 📖 Wiki: [GitHub Wiki](https://github.com/webwerk/wordpress-tools/wiki)
- 💬 Discussions: [GitHub Discussions](https://github.com/webwerk/wordpress-tools/discussions)

## 🙏 Acknowledgments

- WordPress community for WP-CLI
- DDEV team for containerization
- Accessibility community for guidance
- Contributors and testers

---

**Webwerk** - Making WordPress accessible for everyone! ♿✨

Developed at **[Pfennigparade webwerk](https://www.pfennigparade.de/webwerk)** — Pfennigparade's Medienservice builds accessible websites and digital content, with people with physical disabilities in design, programming and editorial roles.
