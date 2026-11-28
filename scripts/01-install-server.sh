#!/usr/bin/env bash
set -euo pipefail
if [[ $(id -u) -eq 0 ]]; then echo 'Run as ubuntu/non-root user (script calls sudo)' >&2; exit 1; fi
if systemctl is-active --quiet k3s; then echo 'k3s server already active; not reinstalling'; exit 0; fi
sudo apt-get update
sudo apt-get install -y curl ca-certificates unzip netcat-openbsd
sudo swapoff -a
printf '
Installing K3s server from https://get.k3s.io ...
'
curl -sfL https://get.k3s.io | sh -
sudo systemctl is-active k3s
sudo k3s kubectl get nodes -o wide
printf '
Get your join token privately on the server using:
 sudo cat /var/lib/rancher/k3s/server/node-token
'
