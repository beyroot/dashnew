#!/usr/bin/env bash

set -u

log() { echo "[deploy] $*"; }

ensure_docroot() {
    mkdir -p /var/www/html
    if [ -f /root/index.html ]; then
        mv -f /root/index.html /var/www/html/index.html
    fi
}

open_firewall() {
    if command -v ufw >/dev/null 2>&1; then
        ufw allow 80 || true
    fi
    if command -v firewall-cmd >/dev/null 2>&1; then
        firewall-cmd --add-service=http --permanent || true
        firewall-cmd --reload || true
    fi
}

label_selinux() {
    if command -v getenforce >/dev/null 2>&1; then
        if [ "$(getenforce)" = "Enforcing" ]; then
            command -v chcon >/dev/null 2>&1 && chcon -t httpd_sys_content_t /var/www/html -R || true
        fi
    fi
}

start_nginx() {
    if command -v systemctl >/dev/null 2>&1; then
        systemctl enable nginx || true
        systemctl restart nginx || systemctl start nginx || service nginx restart || service nginx start || nginx -g 'daemon off' &
    else
        service nginx restart || service nginx start || nginx -g 'daemon off' &
    fi
}

install_nginx() {
    if command -v nginx >/dev/null 2>&1; then
        return 0
    fi
    if command -v apt-get >/dev/null 2>&1; then
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -y && apt-get install -y nginx && return 0
    fi
    if command -v dnf >/dev/null 2>&1; then
        dnf install -y nginx && return 0
    fi
    if command -v yum >/dev/null 2>&1; then
        yum install -y epel-release || true
        yum install -y nginx && return 0
    fi
    return 1
}

start_python_server() {
    if command -v python3 >/dev/null 2>&1; then
        nohup python3 -m http.server 80 --directory /var/www/html >/var/log/simplehttp.log 2>&1 &
        return 0
    fi
    if command -v busybox >/dev/null 2>&1; then
        nohup busybox httpd -f -p 80 -h /var/www/html >/var/log/httpd.log 2>&1 &
        return 0
    fi
    return 1
}

log "Ensuring document root and index.html..."
ensure_docroot
label_selinux || true
open_firewall || true

log "Attempting to install/start nginx, with python http.server fallback..."
if install_nginx; then
    start_nginx || true
else
    start_python_server || true
fi

log "Deployment steps executed."
exit 0

