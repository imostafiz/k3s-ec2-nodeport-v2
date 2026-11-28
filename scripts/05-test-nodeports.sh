#!/usr/bin/env bash
set -euo pipefail
for name in SERVER_PRIVATE_IP WORKER1_PRIVATE_IP WORKER2_PRIVATE_IP; do
 if [[ -z "${!name:-}" ]]; then echo "Missing $name; export the 3 variables first." >&2; exit 1; fi
done
for ip in "$SERVER_PRIVATE_IP" "$WORKER1_PRIVATE_IP" "$WORKER2_PRIVATE_IP"; do
 echo "=== http://${ip}:30080/ ==="
 curl -sS -I --connect-timeout 4 --max-time 8 "http://${ip}:30080/" || true
 done
