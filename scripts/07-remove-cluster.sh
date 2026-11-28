#!/usr/bin/env bash
set -euo pipefail
cat <<'EOF'
Run ONLY on old machines that are being retired and have no valuable workloads or data.
1. On EACH old WORKER: sudo /usr/local/bin/k3s-agent-uninstall.sh
2. On old SERVER:      sudo /usr/local/bin/k3s-uninstall.sh
3. In AWS EC2 console, terminate obsolete VMs only after confirming data is no longer needed.
4. Remove temporary SG rules for ports 30080, 6443, 8472, 10250 if unused.
Uninstall destroys local K3s state. This helper DOES NOT execute destructive actions.
EOF
