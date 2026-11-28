#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
sudo k3s kubectl apply -f manifests/task-manager.yaml
sudo k3s kubectl -n k3s-lab rollout status deployment/task-manager --timeout=180s
sudo k3s kubectl -n k3s-lab get deployment,rs,pods,svc -o wide
printf '
Test on server: curl -I http://$(hostname -I | awk '{print $1}'):30080/
'
printf 'Use any reachable node private IP:30080; public IP:30080 requires public IP + restricted SG access.
'
