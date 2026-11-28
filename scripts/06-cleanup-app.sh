#!/usr/bin/env bash
set -euo pipefail
printf 'Delete ONLY namespace k3s-lab and classroom resources? Type DELETE-LAB: '
read -r answer
[[ "$answer" == 'DELETE-LAB' ]] || { echo 'Cancelled'; exit 1; }
sudo k3s kubectl delete namespace k3s-lab --ignore-not-found
