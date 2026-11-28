#!/usr/bin/env bash
set -euo pipefail
if [[ $(id -u) -eq 0 ]]; then echo 'Run as ubuntu/non-root user' >&2; exit 1; fi
if systemctl is-active --quiet k3s-agent; then echo 'k3s agent already active; verify from server. Not reinstalling.'; exit 0; fi
if systemctl is-active --quiet k3s; then echo 'This machine already runs a K3s server. Stop and inspect before joining.' >&2; exit 1; fi
printf 'K3s SERVER PRIVATE IPv4 address (example 172.31.36.186): '
read -r SERVER_PRIVATE_IP
if [[ ! "$SERVER_PRIVATE_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then echo 'Invalid IPv4 format' >&2; exit 1; fi
export K3S_URL="https://${SERVER_PRIVATE_IP}:6443"
printf 'Checking TCP 6443 connectivity...
'
if ! timeout 8 bash -c 'echo > /dev/tcp/"$1"/6443' _ "$SERVER_PRIVATE_IP" 2>/dev/null; then
  echo "Cannot reach ${SERVER_PRIVATE_IP}:6443. Fix K3s Server SG (TCP 6443 from worker SG), routing, and server service first." >&2
  exit 1
fi
printf 'Paste full token from SERVER /var/lib/rancher/k3s/server/node-token (hidden): '
IFS= read -rs K3S_TOKEN
printf '
'
if [[ -z "$K3S_TOKEN" ]]; then echo 'Token cannot be empty' >&2; exit 1; fi
export K3S_TOKEN
cleanup() { unset K3S_TOKEN K3S_URL SERVER_PRIVATE_IP; }
trap cleanup EXIT
sudo apt-get update
sudo apt-get install -y curl ca-certificates
sudo swapoff -a
printf 'Installing worker agent. Do not interrupt while service starts.
'
curl -sfL https://get.k3s.io | sh -
sudo systemctl is-active k3s-agent
printf '
Now run on SERVER: sudo k3s kubectl get nodes -o wide
'
