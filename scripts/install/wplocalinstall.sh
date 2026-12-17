#!/bin/bash
#
# WordPress Local Installation Script v2.0
# Part of Webwerk WordPress Management Suite
# Focused on Barrierefreiheit (Accessibility)
#
# Description: Installs WordPress locally with various configuration options
# Author: Webwerk Team
# License: MIT
#

set -euo pipefail

# Get script directory for sourcing other files
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly LOG_FILE="${PWD}/webwerk-install.log"

# Git profiles (gp_* functions) - needed by init_config, which runs before the
# helper library is sourced in main()
if [[ -f "${SCRIPT_DIR}/../utils/gitprofiles.sh" ]]; then
    # shellcheck source=../utils/gitprofiles.sh
    source "${SCRIPT_DIR}/../utils/gitprofiles.sh"
fi

#===============================================================================
# CONFIGURATION SECTION
#===============================================================================

# Initialize configuration with derived values
init_config() {
    # Derived values from current directory
    readonly CURRENT_DIR="$(basename "$PWD")"
    
    # Set defaults for variables not configured
    DB_NAME="${DB_NAME:-${CURRENT_DIR//[^a-zA-Z0-9]/_}}"
    # it goes into SQL inside backticks: keep it to safe identifier chars
    [[ "$DB_NAME" =~ ^[A-Za-z0-9_]+$ ]] || { log_error "Invalid database name '$DB_NAME' (letters, digits, _ only)"; exit 1; }
    # Site URL: no hardcoded host. -u/--wp-url wins; otherwise it is built from
    # LOCAL_URL_BASE, which is asked for and saved to the .env when unset.
    # (ddev/docker mode override WP_URL later with http(s)://<site>.localhost.)
    if [[ -z "${WP_URL:-}" && "${INSTALL_MODE:-local}" != "ddev" && "${INSTALL_MODE:-local}" != "docker" ]]; then
        local _base
        _base="$(gp_resolve_base_url)" || exit 1
        WP_URL="${_base}/${CURRENT_DIR}"
    fi
    WP_TITLE="${WP_TITLE:-test${CURRENT_DIR^^}}"
    WP_LOCALE="${WP_LOCALE:-de_DE}"
    WP_ADMIN_USER="${WP_ADMIN_USER:-admin}"
    WP_ADMIN_EMAIL="${WP_ADMIN_EMAIL:-admin@example.com}"
    
    # Generate admin password if not set
    if [[ -z "${WP_ADMIN_PASSWORD:-}" ]]; then
        WP_ADMIN_PASSWORD="$(openssl rand -base64 12)"
    fi
    
    # Repository URL comes from a git profile; nothing about the account is
    # hardcoded. -r/--repo-url bypasses profiles for a one-off clone.
    if [[ -z "${REPO_URL:-}" && "${INSTALL_MODE:-local}" != "bare" ]]; then
        local _profile
        if _profile="$(gp_resolve "${WEBWERK_GIT_PROFILE:-}")"; then
            GIT_PROFILE="$_profile"
            REPO_URL="$(gp_url "$_profile" "$CURRENT_DIR")" || exit 1
            log_info "Git profile '$_profile' -> $REPO_URL"
        else
            exit 1
        fi
    fi

    log_info "Configuration initialized for: $CURRENT_DIR"
}

#===============================================================================
# LOGGING AND OUTPUT FUNCTIONS
#===============================================================================

# Logging functions
log_info() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] INFO: $*" | tee -a "$LOG_FILE"
}

log_warning() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] WARNING: $*" | tee -a "$LOG_FILE" >&2
}

log_error() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $*" | tee -a "$LOG_FILE" >&2
}

log_success() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] SUCCESS: $*" | tee -a "$LOG_FILE"
}

# Error handling
handle_error() {
    local exit_code=$?
    local line_number=$1
    log_error "Script failed at line $line_number with exit code $exit_code"
    log_error "Last command: $BASH_COMMAND"
    exit $exit_code
}

# Set up error trapping
trap 'handle_error $LINENO' ERR

#===============================================================================
# VALIDATION FUNCTIONS
#===============================================================================

# Validate requirements
validate_requirements() {
    local missing_deps=()

    # docker mode: only weser (webserver repo), docker and git
    if [[ "${INSTALL_MODE:-}" == "docker" ]]; then
        local c
        for c in "${WESER:-weser}" docker git; do
            command -v "$c" &>/dev/null || missing_deps+=("$c")
        done
        if [[ ${#missing_deps[@]} -gt 0 ]]; then
            log_error "Missing for docker mode: ${missing_deps[*]} (weser: install.sh of the webserver repo, or set WESER=/path/to/weser)"
            exit 1
        fi
        log_success "weser and docker found, skipping other dependency checks"
        return 0
    fi

    # For DDEV mode, only check for ddev command
    if [[ "${INSTALL_MODE:-}" == "ddev" ]]; then
        if ! command -v ddev &> /dev/null; then
            log_error "DDEV is not installed. Please install DDEV first:"
            log_error "https://ddev.readthedocs.io/en/stable/"
            exit 1
        fi
        log_success "DDEV found, skipping other dependency checks"
        return 0
    fi

    # Check required commands for non-DDEV installations
    local required_commands=("php" "mysql" "git")
    local cmd
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" &> /dev/null; then
            missing_deps+=("$cmd")
        fi
    done

    # Check WP-CLI
    if ! command -v ${WP_CLI_PATH%% *} &> /dev/null; then
        missing_deps+=("wp-cli")
    fi

    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        log_error "Missing required dependencies: ${missing_deps[*]}"
        log_error "Please install missing dependencies and try again"
        exit 1
    fi

    log_success "All requirements validated"
}

# Validate database connection
validate_database() {
    # Skip database validation for DDEV/docker (database runs in container)
    if [[ "${INSTALL_MODE:-}" == "ddev" || "${INSTALL_MODE:-}" == "docker" ]]; then
        log_info "${INSTALL_MODE} mode - skipping host database validation"
        return 0
    fi

    log_info "Validating database connection..."

    if ! MYSQL_PWD="$DB_PASSWORD" mysql -h "$DB_HOST" -u "$DB_USER" -e "SELECT 1;" &>/dev/null; then
        log_error "Cannot connect to database with provided credentials"
        log_error "Host: $DB_HOST, User: $DB_USER"
        exit 1
    fi

    log_success "Database connection validated"
}

#===============================================================================
# INSTALLATION MODES
#===============================================================================

# Install WordPress with all features
install_local_wordpress() {
    log_info "Starting local WordPress installation for: $CURRENT_DIR"
    
    download_wordpress
    create_wp_config
    create_database
    install_wordpress
    setup_webserver_config
    disable_search_indexing
    clone_repository
    setup_license_keys
    set_permissions

    log_success "Local WordPress installation completed"
}

# Install bare WordPress (without git repo)
install_bare_wordpress() {
    log_info "Starting bare WordPress installation for: $CURRENT_DIR"
    
    download_wordpress
    create_wp_config
    create_database
    install_wordpress
    setup_webserver_config

    log_success "Bare WordPress installation completed"
}

# Install WordPress with DDEV
install_ddev_wordpress() {
    log_info "Starting DDEV WordPress installation for: $CURRENT_DIR"

    # Override settings for DDEV
    DB_USER="db"
    DB_PASSWORD="db"
    DB_NAME="db"
    DB_HOST="db"
    WP_CLI_PATH="${SCRIPT_DIR}/../utils/ddev-wp"

    # Hostname <site>.localhost: browsers resolve it to 127.0.0.1 themselves,
    # so it needs no public DNS (nip.io/ddev.site are blocked on networks with
    # DNS-rebinding protection and leak site names) and, on WSL, no Windows
    # hosts file (needs admin). DDEV pins it in the Linux /etc/hosts itself.
    if grep -qi microsoft /proc/version 2>/dev/null \
         && ! ddev config global 2>/dev/null | grep -q 'wsl2-no-windows-hosts-mgt=true'; then
        # otherwise ddev start tries the Windows hosts file and fails without admin
        log_info "Telling DDEV not to edit the Windows hosts file (needs admin; .localhost does not need it)"
        ddev config global --wsl2-no-windows-hosts-mgt=true >/dev/null
    fi
    local host="${CURRENT_DIR}.localhost"
    # http: Windows browsers don't trust DDEV's https certificate without extra setup
    WP_URL="http://${host}"
    log_info "Site hostname: $host"

    if [[ -f ".ddev/config.yaml" ]]; then
        log_info "DDEV configuration found"
        ddev config --project-tld=localhost
    else
        log_info "Initializing DDEV configuration"
        ddev config --project-type=wordpress --docroot=. --project-name="$CURRENT_DIR" \
            --project-tld=localhost
    fi

    # Add entry to Windows hosts file if -W flag is set
    if [[ "${USE_WINDOWS_HOSTS:-false}" == true ]]; then
        local win_hosts="/mnt/c/Windows/System32/drivers/etc/hosts"
        local hostname="${WP_URL}"
        if [[ -f "$win_hosts" ]] && ! grep -q "$hostname" "$win_hosts" 2>/dev/null; then
            log_info "Adding $hostname to Windows hosts file"
            echo "127.0.0.1 $hostname" | sudo tee -a "$win_hosts" >/dev/null && \
                log_success "Added $hostname to Windows hosts file" || \
                log_warning "Could not write to Windows hosts file (admin rights required)"
        fi
    fi

    log_info "Starting DDEV containers"
    ddev start
    
    download_wordpress
    create_ddev_config
    install_wordpress
    disable_search_indexing
    setup_webserver_config
    clone_repository
    setup_license_keys
    set_permissions
    
    log_success "DDEV WordPress installation completed"
}

# Install WordPress in a weser docker project (webserver repo: nginx + PHP-FPM
# + MariaDB + Redis behind Traefik, https://<site>.localhost with mkcert).
install_docker_wordpress() {
    log_info "Starting docker (weser) WordPress installation for: $CURRENT_DIR"
    local weser="${WESER:-weser}" name
    # weser project names: a-z 0-9 -
    name="$(tr 'A-Z_.' 'a-z--' <<<"$CURRENT_DIR")"
    DB_USER="wp"; DB_PASSWORD="wp"; DB_NAME="wp"; DB_HOST="db"
    WP_CLI_PATH="${SCRIPT_DIR}/../utils/weser-wp"
    WP_URL="https://${name}.localhost"
    log_info "Site hostname: ${name}.localhost"

    [[ -f ".weser/.env" ]] || "$weser" project init -t wp -n "$name" || exit 1
    "$weser" project up || exit 1

    # The wordpress:fpm entrypoint copies core and writes wp-config.php on first
    # start; wait for it so WP-CLI below doesn't race that copy.
    local i
    for i in $(seq 1 60); do
        [[ -f wp-config.php ]] && break
        sleep 1
    done
    [[ -f wp-config.php ]] || { log_error "Container did not finish copying WordPress (see: docker logs weser-${name}-php-1)"; exit 1; }

    download_wordpress
    create_wp_config
    $WP_CLI_PATH config set WP_REDIS_HOST redis   # Redis Object Cache plugin reads this
    install_wordpress
    disable_search_indexing
    clone_repository
    setup_license_keys

    log_success "Docker WordPress installation completed"
}

#===============================================================================
# CORE INSTALLATION FUNCTIONS
#===============================================================================

download_wordpress() {
    log_info "Downloading WordPress core (locale: $WP_LOCALE)"
    $WP_CLI_PATH core download --locale="$WP_LOCALE" --force
    log_success "WordPress core downloaded"
}

create_wp_config() {
    log_info "Creating wp-config.php"
    log_info "Using database host: $DB_HOST"
    
    if [[ -f "wp-config.php" ]]; then
        log_warning "wp-config.php exists, removing..."
        rm wp-config.php
    fi
    
    $WP_CLI_PATH config create \
        --dbname="$DB_NAME" \
        --dbuser="$DB_USER" \
        --dbpass="$DB_PASSWORD" \
        --dbhost="$DB_HOST" \
        --force
    
    log_success "wp-config.php created"
}

create_ddev_config() {
    log_info "Creating DDEV wp-config.php"
    ddev wp config create \
        --dbname=db \
        --dbuser=db \
        --dbpass=db \
        --dbhost=db \
        --skip-check \
        --force
    log_success "DDEV wp-config.php created"
}

create_database() {
    log_info "Creating database: $DB_NAME"
    # db reset wipes the DB: never do that to one that already holds tables
    # (a re-install, or another site whose dir name maps to the same DB name)
    # without asking. No terminal -> refuse.
    local n
    n="$($WP_CLI_PATH db tables --all-tables 2>/dev/null | wc -l)" || n=0
    if [[ "$n" -gt 0 ]]; then
        log_warning "Database '$DB_NAME' already has $n table(s) - installing will WIPE it"
        local reply=""
        gp_have_tty && read -r -p "Wipe database '$DB_NAME'? [y/N] " reply </dev/tty >/dev/tty 2>&1
        [[ "$reply" =~ ^[Yy]$ ]] || { log_error "Aborted: database '$DB_NAME' left untouched (use -N to pick another name)"; exit 1; }
    fi
    $WP_CLI_PATH db reset --yes || {
        log_warning "Database reset failed, creating new database"
        MYSQL_PWD="$DB_PASSWORD" mysql -h "$DB_HOST" -u "$DB_USER" -e "DROP DATABASE IF EXISTS \`$DB_NAME\`; CREATE DATABASE \`$DB_NAME\`;"
    }
    log_success "Database created: $DB_NAME"
}

install_wordpress() {
    log_info "Installing WordPress"
    log_info "Site URL: $WP_URL"
    log_info "Admin User: $WP_ADMIN_USER"
    log_info "Admin Email: $WP_ADMIN_EMAIL"

    if [[ "${WP_MULTISITE:-false}" == "true" ]]; then
        log_info "Multisite mode enabled"
        local subdomains_flag=""
        [[ "${WP_MULTISITE_SUBDOMAINS:-false}" == "true" ]] && subdomains_flag="--subdomains"

        $WP_CLI_PATH core multisite-install \
            --url="$WP_URL" \
            --title="$WP_TITLE" \
            --admin_user="$WP_ADMIN_USER" \
            --admin_password="$WP_ADMIN_PASSWORD" \
            --admin_email="$WP_ADMIN_EMAIL" \
            --skip-email \
            $subdomains_flag
    else
        $WP_CLI_PATH core install \
            --url="$WP_URL" \
            --title="$WP_TITLE" \
            --admin_user="$WP_ADMIN_USER" \
            --admin_password="$WP_ADMIN_PASSWORD" \
            --admin_email="$WP_ADMIN_EMAIL" \
            --skip-email
    fi

    log_success "WordPress installed successfully"
    log_info "Admin credentials - User: $WP_ADMIN_USER, Password: $WP_ADMIN_PASSWORD"
}

# git clone fetches every branch but only creates a local one for the default
# branch. Create a local tracking branch for each remaining remote branch, so
# `ww get branch -l` / `set branch` see them without an extra checkout.
# $1 = repository directory
track_all_branches() {
    local repo_dir="$1"
    local created=0 branch

    log_info "Creating local branches for all remote branches"

    # lstrip=3 drops "refs/remotes/origin/"; refs/remotes/origin/HEAD is skipped
    while read -r branch; do
        [[ -z "$branch" || "$branch" == "HEAD" ]] && continue
        # already checked out (default branch) or otherwise present
        git -C "$repo_dir" show-ref --verify --quiet "refs/heads/$branch" && continue

        if git -C "$repo_dir" branch --track "$branch" "origin/$branch" >/dev/null 2>&1; then
            log_info "  branch: $branch"
            created=$((created + 1))
        else
            log_warning "  could not create branch: $branch"
        fi
    done < <(git -C "$repo_dir" for-each-ref --format='%(refname:lstrip=3)' 'refs/remotes/origin/**')

    log_success "$created additional branch(es) available locally"
}

# Activate the site theme. With THEME_NAME set, activate that theme directly;
# otherwise auto-detect: try the agency theme "webwerk", then the site dir name,
# then the dir name with a trailing -suffix stripped (e.g. acme-relaunch -> acme).
# If nothing matches and we're interactive (not batch), prompt to pick one of the
# installed themes. Best-effort: a miss only warns, it never fails the install.
activate_site_theme() {
    local explicit="${THEME_NAME:-}"

    if [[ -n "$explicit" ]]; then
        log_info "Activating theme: $explicit"
        if ${WP_CLI_PATH} theme activate "$explicit" 2>/dev/null; then
            log_success "Theme activated: $explicit"
            return 0
        fi
        log_warning "Could not activate theme: $explicit"
        return 1
    fi

    local dir candidates name installed
    dir="$(basename "$PWD")"
    candidates=("webwerk" "$dir")
    [[ "$dir" == *-* ]] && candidates+=("${dir%-*}")

    installed="$(${WP_CLI_PATH} theme list --field=name 2>/dev/null || true)"
    if [[ -z "$installed" ]]; then
        log_warning "Could not list themes; skipping theme activation"
        return 1
    fi

    for name in "${candidates[@]}"; do
        if grep -qxF "$name" <<<"$installed"; then
            log_info "Activating theme: $name (auto-detected)"
            if ${WP_CLI_PATH} theme activate "$name" 2>/dev/null; then
                log_success "Theme activated: $name"
                return 0
            fi
            log_warning "Found but could not activate theme: $name"
            return 1
        fi
    done

    # Nothing matched. If interactive (and not a batch install), let the user pick
    # from the installed themes. stdout may be piped to the progress bar, so do the
    # menu/prompt over /dev/tty.
    if [[ "${WEBWERK_BATCH:-0}" != "1" ]] && [[ -t 0 ]]; then
        local themes choice idx target i
        mapfile -t themes <<<"$installed"
        {
            echo ""
            echo "No matching theme (tried: ${candidates[*]}). Installed themes:"
            for (( i=0; i<${#themes[@]}; i++ )); do
                printf '  %d) %s\n' "$((i+1))" "${themes[i]}"
            done
            printf 'Activate which theme? (number/name, or Enter to skip): '
        } >/dev/tty
        IFS= read -r choice </dev/tty || choice=""
        if [[ -z "$choice" ]]; then
            log_warning "No theme selected; active theme unchanged"
            return 1
        fi
        if [[ "$choice" =~ ^[0-9]+$ ]]; then
            idx=$(( choice - 1 ))
            if (( idx >= 0 && idx < ${#themes[@]} )); then
                target="${themes[idx]}"
            else
                log_warning "Invalid number: $choice; active theme unchanged"
                return 1
            fi
        else
            target="$choice"
        fi
        log_info "Activating theme: $target (selected)"
        if ${WP_CLI_PATH} theme activate "$target" 2>/dev/null; then
            log_success "Theme activated: $target"
            return 0
        fi
        log_warning "Could not activate theme: $target"
        return 1
    fi

    log_warning "No matching theme installed (tried: ${candidates[*]}); active theme unchanged"
    return 1
}

clone_repository() {
    if [[ -z "${REPO_URL:-}" ]]; then
        log_warning "No repository URL specified, skipping git clone"
        return 0
    fi
    
    log_info "Cloning repository: $REPO_URL"
    
    if [[ -d "./wp-content/" ]]; then
        log_warning "Removing existing wp-content directory"
        rm -rf ./wp-content/
    fi
    
    if git clone "$REPO_URL" wp-content; then
        log_success "Repository cloned successfully"

        if [[ "${CLONE_ALL_BRANCHES:-false}" == "true" ]]; then
            track_all_branches wp-content
        fi

        if [[ "${ACTIVATE_PLUGINS:-true}" == "true" ]]; then
            log_info "Activating all plugins"
            $WP_CLI_PATH plugin activate --all
            log_success "All plugins activated"
        else
            log_info "Skipping plugin activation (--no-activate)"
        fi

        if [[ "${ACTIVATE_THEME:-false}" == "true" ]]; then activate_site_theme || true; fi
    else
        log_error "Failed to clone repository: $REPO_URL"
        return 1
    fi
}

setup_license_keys() {
    log_info "Setting up license keys"
    
    # ACF Pro License
    if [[ -n "${ACF_PRO_LICENSE:-}" ]]; then
        setup_acf_license
    else
        log_warning "ACF_PRO_LICENSE not found in ~/.keys"
    fi
    
    # WPMDB License  
    if [[ -n "${WPMDB_LICENCE:-}" ]]; then
        setup_wpmdb_license
    else
        log_warning "WPMDB_LICENCE not found in ~/.keys"
    fi
    
    # Akeeba Download ID
    if [[ -n "${AKEEBA_DOWNLOAD_ID:-}" ]]; then
        setup_akeeba_download_id
    else
        log_warning "AKEEBA_DOWNLOAD_ID not found in ~/.keys"
    fi
}

setup_acf_license() {
    log_info "Setting up ACF Pro license"
    if ! grep -q "ACF_PRO_LICENSE" wp-config.php; then
        cat >> wp-config.php << EOF

/* ACF Pro License */
if (!defined('ACF_PRO_LICENSE')) {
    define('ACF_PRO_LICENSE', '$ACF_PRO_LICENSE');
}
EOF
        log_success "ACF Pro license added to wp-config.php"
    else
        log_info "ACF Pro license already exists in wp-config.php"
    fi
}

setup_wpmdb_license() {
    log_info "Setting up WP Migrate DB Pro license"
    if ! grep -q "WPMDB_LICENCE" wp-config.php; then
        cat >> wp-config.php << EOF

/* WP Migrate DB Pro License */
if (!defined('WPMDB_LICENCE')) {
    define('WPMDB_LICENCE', '$WPMDB_LICENCE');
}
EOF
        log_success "WPMDB license added to wp-config.php"
    else
        log_info "WPMDB license already exists in wp-config.php"
    fi
}

setup_akeeba_download_id() {
    log_info "Setting up Akeeba Download ID in database"
    
    # Add Akeeba Download ID to wp_options table
    $WP_CLI_PATH option update akeeba_download_id "$AKEEBA_DOWNLOAD_ID"
    
    log_success "Akeeba Download ID added to database"
}

setup_htaccess() {
    log_info "Creating .htaccess file"

    # Get directory structure for RewriteBase
    local parent_dir current_dir target_directory
    parent_dir="$(basename "$(dirname "$PWD")")"
    current_dir="$(basename "$PWD")"
    target_directory="/$parent_dir/$current_dir"

    cat > .htaccess << EOF
<IfModule mod_rewrite.c>
RewriteEngine On

# Force HTTPS
RewriteCond %{HTTPS} !=on
RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]

# WordPress specific rules
RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]
RewriteBase $target_directory
RewriteRule ^index\.php$ - [L]
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule . $target_directory/index.php [L]

# webwerk hardening: block PHP execution in uploads
RewriteRule ^wp-content/uploads/.*\.php$ - [F,L]
</IfModule>

# webwerk hardening: security headers (HSTS requires the site to be HTTPS)
<IfModule mod_headers.c>
Header set X-Content-Type-Options "nosniff"
Header set X-Frame-Options "SAMEORIGIN"
Header always set Strict-Transport-Security "max-age=31536000; includeSubDomains"
</IfModule>

# webwerk hardening: protect sensitive files
<FilesMatch "^(wp-config\.php|readme\.html|xmlrpc\.php)$">
Require all denied
</FilesMatch>
EOF

    chmod 644 .htaccess
    log_success ".htaccess created with RewriteBase: $target_directory"
}

setup_nginx_config() {
    log_info "Generating nginx config (LEMP mode, skipping .htaccess)"

    local php_fpm="${PHP_FPM_SOCKET:-unix:/run/php/php-fpm.sock}"
    local max_body="${PHP_POST_MAX_SIZE:-${PHP_UPLOAD_MAX_FILESIZE:-64M}}"
    local server_name="${WP_URL#https://}"
    server_name="${server_name#http://}"
    server_name="${server_name%%/*}"

    local security_blocks=""
    if [[ "${NGINX_PRODUCTION:-false}" == "true" ]]; then
        security_blocks="
    location ~ /\.(ht|git) {
        deny all;
    }

    location = /xmlrpc.php {
        deny all;
    }

    location = /wp-config.php {
        deny all;
    }

    location ~* /wp-content/uploads/.*\.php\$ {
        deny all;
    }

    add_header X-Content-Type-Options nosniff;
    add_header X-Frame-Options SAMEORIGIN;
    add_header X-XSS-Protection \"1; mode=block\";
    add_header Strict-Transport-Security \"max-age=31536000; includeSubDomains\" always;"
    fi

    cat > nginx.conf << EOF
# WordPress Nginx Configuration - Generated by Webwerk
# Copy to /etc/nginx/sites-available/${CURRENT_DIR}.conf and enable:
#   sudo ln -s /etc/nginx/sites-available/${CURRENT_DIR}.conf /etc/nginx/sites-enabled/
#   sudo nginx -t && sudo systemctl reload nginx

server {
    listen 80;
    server_name ${server_name};
    root ${PWD};
    index index.php;

    client_max_body_size ${max_body};

    location / {
        try_files \$uri \$uri/ /index.php?\$args;
    }

    location ~ \.php$ {
        include fastcgi_params;
        fastcgi_pass ${php_fpm};
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
    }
${security_blocks}
}
EOF

    chmod 644 nginx.conf
    log_success "nginx.conf created for: $server_name"
    log_info "Adjust PHP_FPM_SOCKET in .env if your socket path differs (current: ${php_fpm})"
}

setup_webserver_config() {
    # Auto-detect the stack when --lemp/--lamp wasn't given (detect_webserver is
    # exported by the dispatcher; fall back to nginx if it isn't available).
    if [[ -z "${WEBSERVER_TYPE:-}" ]]; then
        if type detect_webserver >/dev/null 2>&1; then
            WEBSERVER_TYPE="$(detect_webserver)"
        else
            WEBSERVER_TYPE=nginx
        fi
        log_info "Web server not specified, auto-detected: $WEBSERVER_TYPE (override with --lemp/--lamp)"
    fi
    if [[ "$WEBSERVER_TYPE" != "apache" ]]; then
        setup_nginx_config
    else
        setup_htaccess
    fi
}

disable_search_indexing() {
    log_info "Disabling search engine indexing for development"
    $WP_CLI_PATH option update blog_public 0
    log_success "Search engine indexing disabled"
}

set_permissions() {
    log_info "Setting file permissions"
    
    # Set proper ownership (adjust as needed for your system)
    if command -v chown &> /dev/null && [[ -n "${WEBSERVER_USER:-}" ]] && [[ "$EUID" -eq 0 ]]; then
        chown -R "$WEBSERVER_USER:$WEBSERVER_USER" wp-content/
        log_success "Ownership set to $WEBSERVER_USER"
    fi
    
    # Set proper permissions for uploads
    chmod -R 755 wp-content/uploads/ 2>/dev/null || {
        log_warning "Could not set permissions for wp-content/uploads (may not exist yet)"
    }
    
    log_success "File permissions configured"
}

#===============================================================================
# COMMAND LINE INTERFACE
#===============================================================================

show_help() {
    cat << EOF
WordPress Local Installation Script v2.0
=========================================

USAGE:
  ww install [local|bare|ddev|docker] [OPTIONS]
  ww install -h    (this help)

TLDR:
  ww install                         # local install (default)
  ww install ddev -G arbeit          # DDEV install with the 'arbeit' git profile
  ww install bare                    # bare install without repo
  ww install docker                  # weser docker project, https://<dir>.localhost

  Direct call (advanced):
    $0 [local|bare|ddev|docker] [OPTIONS]

INSTALLATION MODES:
  local     Local WordPress installation with git repository (default)
  bare      Bare WordPress installation without git repository
  ddev      DDEV-based WordPress installation
  docker    Docker via 'weser project' from the webserver repo
            (nginx + PHP-FPM + MariaDB + Redis, https://<dir>.localhost)

BATCH (multiple sites):
  -A                    Install into every empty subdirectory of the current dir
                        (non-interactive); the dir name is the site/repo name
  -a                    Same, but prompt y/n/x per subdirectory

DATABASE OPTIONS:
  -H, --db-host=HOST    Database hostname (default: localhost)
  -U, --db-user=USER    Database username (default: wordpress)
  -P, --db-password=PASS  Database password
  -N, --db-name=NAME    Database name (default: current directory name)

WORDPRESS OPTIONS:
  -u, --wp-url=URL      WordPress site URL
  -b, --base-url=URL    Base URL for local dev (sets LOCAL_URL_BASE, e.g.
                        netcup.local). Nothing is hardcoded: with no -b, no -u
                        and no LOCAL_URL_BASE you are asked for it once and it
                        is saved to the .env
  -t, --wp-title=TITLE  WordPress site title
  --wp-admin-user=USER, --wpu=USER   WordPress admin username (default: admin)
  --wp-admin-pass=PASS, --wpp=PASS   WordPress admin password (auto-generated if unset)
  -e, --wp-admin-email=EMAIL, --wpe=EMAIL   WordPress admin email
  -T, --theme[=NAME]    After cloning, activate the site theme. With no NAME,
                        auto-detect: try "webwerk", then the dir name, then the
                        dir name with a trailing -suffix stripped (e.g.
                        acme-relaunch -> acme); activates the first one installed
  --no-activate         Don't activate the cloned plugins (default: activate all)

GIT OPTIONS:
  -G, --git-profile=NAME  Git profile to clone with. A profile holds the git
                        user, the host and the protocol; nothing is hardcoded.
                        Without -G the default profile (GIT_PROFILE) is used;
                        with no profiles at all you are asked to create one.
                          ww get profiles            list them
                          ww set profile add         add one
                          ww set profile edit NAME   change one
  -r, --repo-url=URL    Full repository URL - bypasses profiles for one clone
  -B, --all-branches    Create a local branch for every remote branch, not just
                        the default one (e.g. live, staging); stays on the
                        default branch after cloning

OTHER OPTIONS:
  -w, --wp-cli=PATH     Path to WP-CLI executable (default: wp)
  -d, --target-dir=DIR  Target installation directory (default: current dir)
  --lemp, --nginx       Generate nginx.conf (LEMP stack)
  --lamp, --apache      Generate .htaccess instead of nginx.conf (LAMP stack)
                        (default: auto-detect the running web server; nginx if unsure)
  -X, --production      Add nginx security hardening (deny xmlrpc/uploads-PHP, headers, HSTS)
  -m, --multisite       Install as WordPress Multisite (wp core multisite-install)
  -s, --subdomains      Use subdomain network (default: subdirectory); requires --multisite
  -v, --verbose         Show full install log instead of the progress bar
  --debug               Enable debug mode
  --help                Show this help message

EXAMPLES:
    ww install --wp-title="My Site"
    ww install local --wp-title="My Site"
    ww install ddev -G arbeit
    ww install ddev                           # http://<dir>.localhost, no admin needed
    ww install bare --db-host=127.0.0.1

CONFIGURATION FILES:
  .env          Environment variables (optional)
  ~/.keys       License keys (ACF_PRO_LICENSE, WPMDB_LICENCE, AKEEBA_DOWNLOAD_ID)

For more information, visit: https://github.com/ojnickel/ww-wpms
EOF
}

parse_arguments() {
    # Initialize optional flags
    USE_WINDOWS_HOSTS=false
    ACTIVATE_THEME=false
    THEME_NAME=""
    ACTIVATE_PLUGINS=true   # activate all cloned plugins by default; --no-activate opts out
    CLONE_ALL_BRANCHES=false  # only the default branch becomes local; -B/--all-branches opts in

    # First argument is the installation mode (local/bare/ddev/docker)
    local mode="${1:-local}"

    # Validate mode
    case "$mode" in
        local|bare|ddev|docker)
            # Valid mode, continue
            ;;
        --*)
            # Old-style flag passed as first argument, default to local mode
            mode="local"
            # Don't shift, process this as a regular argument
            ;;
        *)
            log_error "Invalid installation mode: $mode"
            log_error "Valid modes: local, bare, ddev, docker"
            exit 1
            ;;
    esac

    # If mode was consumed, shift it
    if [[ "$mode" != "--"* ]]; then
        shift
    fi

    # Expand combined short flags (e.g. -nG -> -n -G)
    local expanded=()
    for arg in "$@"; do
        if [[ "$arg" =~ ^-[^-][a-zA-Z]+$ ]]; then
            for ((i=1; i<${#arg}; i++)); do
                expanded+=("-${arg:$i:1}")
            done
        else
            expanded+=("$arg")
        fi
    done
    set -- "${expanded[@]}"

    local skip_next=false

    while [[ $# -gt 0 ]]; do
        if [[ "$skip_next" == true ]]; then
            skip_next=false
            shift
            continue
        fi

        case $1 in
            --mode=*)
                # Keep backward compatibility with --mode flag
                mode="${1#*=}"
                ;;
            --db-host=*)
                DB_HOST="${1#*=}"
                ;;
            --db-user=*)
                DB_USER="${1#*=}"
                ;;
            --db-password=*)
                DB_PASSWORD="${1#*=}"
                ;;
            --db-name=*)
                DB_NAME="${1#*=}"
                ;;
            --wp-url=*)
                WP_URL="${1#*=}"
                ;;
            --base-url=*)
                LOCAL_URL_BASE="${1#*=}"
                ;;
            -b)
                if [[ -z "${2:-}" ]]; then
                    log_error "-b requires an argument (base URL)"
                    exit 1
                fi
                LOCAL_URL_BASE="$2"
                skip_next=true
                ;;
            --wp-title=*)
                WP_TITLE="${1#*=}"
                ;;
            --wp-admin-user=*|--wpu=*)
                WP_ADMIN_USER="${1#*=}"
                ;;
            --wp-admin-pass=*|--wpp=*)
                WP_ADMIN_PASSWORD="${1#*=}"
                ;;
            --wp-admin-email=*|--wpe=*)
                WP_ADMIN_EMAIL="${1#*=}"
                ;;
            --repo-url=*)
                REPO_URL="${1#*=}"
                ;;
            --git-user=*|--git-protocol=*)
                log_error "${1%%=*} was replaced by git profiles"
                log_error "Use: ww set profile add|edit NAME   (user, host and protocol live there)"
                log_error "Then: ww install -G NAME   (or -r URL for a one-off clone)"
                exit 1
                ;;
            --git-profile=*|--git-host=*)
                WEBWERK_GIT_PROFILE="${1#*=}"
                ;;
            -G)
                if [[ -z "${2:-}" ]]; then
                    log_error "-G requires an argument (git profile name)"
                    exit 1
                fi
                WEBWERK_GIT_PROFILE="$2"
                skip_next=true
                ;;
            --wp-cli=*)
                WP_CLI_PATH="${1#*=}"
                ;;
            --target-dir=*)
                cd "${1#*=}" || {
                    log_error "Cannot change to directory: ${1#*=}"
                    exit 1
                }
                ;;
            -n|--nip-io)
                log_error "$1 was removed: ddev sites use http://<dir>.localhost (no DNS, no admin)"
                exit 1
                ;;
            -W|--windows-hosts)
                USE_WINDOWS_HOSTS=true
                ;;
            --lemp|--nginx)
                WEBSERVER_TYPE=nginx
                ;;
            --lamp|--apache)
                WEBSERVER_TYPE=apache
                ;;
            --production)
                NGINX_PRODUCTION=true
                ;;
            --multisite)
                WP_MULTISITE=true
                ;;
            --subdomains)
                WP_MULTISITE_SUBDOMAINS=true
                ;;
            --theme=*)
                ACTIVATE_THEME=true
                THEME_NAME="${1#*=}"
                ;;
            -T|--theme)
                ACTIVATE_THEME=true
                ;;
            --no-activate)
                ACTIVATE_PLUGINS=false
                ;;
            -B|--all-branches)
                CLONE_ALL_BRANCHES=true
                ;;
            # Short aliases for the long options above (take the next arg as value)
            -w) [[ -z "${2:-}" ]] && { log_error "-w requires an argument"; exit 1; }; WP_CLI_PATH="$2"; skip_next=true ;;
            -d) [[ -z "${2:-}" ]] && { log_error "-d requires an argument"; exit 1; }; cd "$2" || { log_error "Cannot change to directory: $2"; exit 1; }; skip_next=true ;;
            -t) [[ -z "${2:-}" ]] && { log_error "-t requires an argument"; exit 1; }; WP_TITLE="$2"; skip_next=true ;;
            -u) [[ -z "${2:-}" ]] && { log_error "-u requires an argument"; exit 1; }; WP_URL="$2"; skip_next=true ;;
            -e) [[ -z "${2:-}" ]] && { log_error "-e requires an argument"; exit 1; }; WP_ADMIN_EMAIL="$2"; skip_next=true ;;
            -r) [[ -z "${2:-}" ]] && { log_error "-r requires an argument"; exit 1; }; REPO_URL="$2"; skip_next=true ;;
            -g|-p)
                log_error "$1 was replaced by git profiles (user, host and protocol live there)"
                log_error "Use: ww set profile add|edit NAME, then: ww install -G NAME"
                log_error "Or bypass profiles for one clone: ww install -r URL"
                exit 1 ;;
            -H) [[ -z "${2:-}" ]] && { log_error "-H requires an argument"; exit 1; }; DB_HOST="$2"; skip_next=true ;;
            -U) [[ -z "${2:-}" ]] && { log_error "-U requires an argument"; exit 1; }; DB_USER="$2"; skip_next=true ;;
            -P) [[ -z "${2:-}" ]] && { log_error "-P requires an argument"; exit 1; }; DB_PASSWORD="$2"; skip_next=true ;;
            -N) [[ -z "${2:-}" ]] && { log_error "-N requires an argument"; exit 1; }; DB_NAME="$2"; skip_next=true ;;
            -m) WP_MULTISITE=true ;;
            -s) WP_MULTISITE_SUBDOMAINS=true ;;
            -X) NGINX_PRODUCTION=true ;;
            -a|-A)
                : # batch (multi-site) flags handled by the webwerk dispatcher; no-op here
                ;;
            -v|--verbose)
                : # handled by the webwerk dispatcher (full logs vs progress bar); no-op here
                ;;
            --debug)
                set -x
                ;;
            --help)
                show_help
                exit 0
                ;;
            *)
                log_error "Unknown argument: $1"
                log_error "Use --help for usage information"
                exit 1
                ;;
        esac
        shift
    done

    # Set installation mode
    INSTALL_MODE="$mode"
}

#===============================================================================
# MAIN EXECUTION
#===============================================================================

main() {
    # Handle help before anything else
    for arg in "$@"; do
        if [[ "$arg" == "-h" || "$arg" == "--help" ]]; then
            show_help
            exit 0
        fi
    done

    log_info "Starting WordPress Local Installation Script v2.0"
    log_info "Working directory: $PWD"

    # Note: Configuration is loaded by dispatcher script
    # All environment variables and license keys are already available

    # Parse command line arguments
    parse_arguments "$@"
    
    # Initialize derived configuration
    init_config
    
    # Validate system requirements
    validate_requirements
    validate_database
    
    # Source required helper functions (if not already loaded by dispatcher)
    if [[ -f "${SCRIPT_DIR}/../utils/wphelpfunctions.sh" ]]; then
        # shellcheck source=../utils/wphelpfunctions.sh
        source "${SCRIPT_DIR}/../utils/wphelpfunctions.sh" || true
    else
        log_error "Required file wphelpfunctions.sh not found in ${SCRIPT_DIR}/../utils/"
        exit 1
    fi
    
    # Execute installation based on mode
    case "$INSTALL_MODE" in
        "local")
            install_local_wordpress
            ;;
        "bare")
            install_bare_wordpress
            ;;
        "ddev")
            install_ddev_wordpress
            ;;
        "docker")
            install_docker_wordpress
            ;;
        *)
            log_error "Invalid installation mode: $INSTALL_MODE"
            log_error "Valid modes: local, bare, ddev, docker"
            exit 1
            ;;
    esac
    
    # Display summary
    log_success "Installation completed successfully!"
    log_info "Site URL: $WP_URL"
    log_info "Admin User: $WP_ADMIN_USER"
    log_info "Admin Password: $WP_ADMIN_PASSWORD"
    log_info "Database: $DB_NAME on $DB_HOST"
    log_info "Log file: $LOG_FILE"
}

# Execute main function with all arguments
main "$@"
