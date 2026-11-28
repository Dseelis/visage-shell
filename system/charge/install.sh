#!/usr/bin/bash
set -euo pipefail
if [[ $# != 1 || ! "$1" =~ ^([1-9][0-9]?|100)$ ]]; then
    echo 'Charge limit must be between 1 and 100' >&2
    exit 2
fi
assets=$(/usr/bin/dirname -- "${BASH_SOURCE[0]}")
/usr/bin/install -D -o root -g root -m 0755 -- "$assets/visage-charge" /usr/local/libexec/visage-charge
for unit in visage-core-charge.service visage-core-charge.timer; do
    /usr/bin/install -D -o root -g root -m 0644 -- "$assets/$unit" "/etc/systemd/system/$unit"
done
/usr/bin/systemctl daemon-reload
/usr/local/libexec/visage-charge "$1"
/usr/bin/systemctl enable --now visage-core-charge.timer
