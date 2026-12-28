#!/bin/sh
# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

set -eu

staging=${1:?staging directory is required}
case "$staging" in
    /tmp/eglantine-reports-*) ;;
    *)
        echo "staging directory must be under /tmp/eglantine-reports-*" >&2
        exit 2
        ;;
esac

target=/opt/eglantine-reports
for name in server.py privacy.html; do
    if [ ! -f "$staging/$name" ]; then
        echo "missing $staging/$name" >&2
        exit 2
    fi
done

backup=$(mktemp -d)
trap 'rm -rf "$backup"' EXIT
cp -a "$target/server.py" "$backup/server.py"
cp -a "$target/privacy.html" "$backup/privacy.html"

restore() {
    cp -a "$backup/server.py" "$target/server.py"
    cp -a "$backup/privacy.html" "$target/privacy.html"
    systemctl restart eglantine-reports || true
}

install -o root -g root -m 0644 "$staging/server.py" "$target/server.py"
install -o root -g root -m 0644 "$staging/privacy.html" "$target/privacy.html"

systemctl restart eglantine-reports
attempt=0
while [ "$attempt" -lt 30 ]; do
    if curl -fsS --max-time 2 http://127.0.0.1:8770/healthz >/dev/null 2>&1; then
        echo "deployed and healthy"
        exit 0
    fi
    attempt=$((attempt + 1))
    sleep 1
done

echo "health check failed; restoring previous files" >&2
restore
exit 1
