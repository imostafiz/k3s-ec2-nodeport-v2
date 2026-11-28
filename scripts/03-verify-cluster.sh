#!/usr/bin/env bash
set -euo pipefail
K='sudo k3s kubectl'
sudo k3s kubectl get nodes -o wide
sudo k3s kubectl get pods -n kube-system -o wide
printf '
The three nodes should be Ready before deployment.
'
