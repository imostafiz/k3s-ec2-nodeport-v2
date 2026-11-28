# K3s EC2 Troubleshooting

## Worker sits at `[INFO] systemd: Starting k3s-agent`

On Worker:

```bash
sudo systemctl status k3s-agent --no-pager -l
sudo journalctl -u k3s-agent -n 40 --no-pager -l
curl -vk --connect-timeout 5 --max-time 10 https://SERVER_PRIVATE_IP:6443/cacerts
```

If `failed to get CA certs` and `context deadline exceeded`, **test TCP 6443 connectivity first**. On Server:

```bash
sudo systemctl is-active k3s
sudo ss -lntp | grep 6443
```

Fix AWS inbound TCP 6443 on Server **from Worker Security Group**, outbound, routing, host firewall and NACLs. A local Agent proxy URL `https://127.0.0.1:6444/cacerts` is internal to the Worker; do not open public port 6444. Only after connectivity fixes, `sudo systemctl restart k3s-agent` on Worker, then `sudo k3s kubectl get nodes -o wide` on Server.

## Worker `kubectl` errors on `localhost:8080`

A Worker typically lacks a Kubernetes admin kubeconfig. Run `sudo k3s kubectl get nodes` on the Server, not the Worker. Worker diagnostics: `sudo systemctl status k3s-agent --no-pager`.

## Token prompt misunderstood

```bash
read -rsp 'K3s token: ' K3S_TOKEN
# PASTE the token at the invisible input prompt; press Enter
# THEN run these separately:
echo
export K3S_TOKEN
```

Do **not** type `echo export K3S_TOKEN`, and do not share token in screenshots. You can test presence with `test -n "$K3S_TOKEN" && echo 'Token entered'`. Check the final join from the Server. Environment variables are shell-session scoped. The installation config retains the token, so `unset` doesn't unjoin the agent.

## Cannot access `NodeIP:30080`

1. Ensure `sudo k3s kubectl -n k3s-lab get pod,svc -o wide` shows Running/Ready Pod and NodePort `80:30080/TCP`.
2. Check `sudo k3s kubectl -n k3s-lab get endpointslices -l kubernetes.io/service-name=task-manager` for ready backends.
3. **Test private IPs** from the Server using `curl -I http://NODE_PRIVATE_IP:30080/`. Do **not** test NodePort on `localhost` because localhost NodePort support depends on proxy configuration.
4. Ensure the shared node SG permits internal TCP 30080 and Flannel UDP 8472 (both self-referencing). Check host firewall and NACLs. If only cross-node traffic fails, inspect Flannel and kube-proxy Service rules.
5. **Public browser** requires public IPv4 assigned to each specific EC2 node, reachable subnet route, SG inbound TCP 30080 from your laptop public `/32`, outbound path, and no restrictive NACL.
6. `172.31.x.x` private IP addresses are not reachable directly from home/laptop via Internet.
7. K3s packaged `traefik`/ServiceLB is NOT needed for this NodePort lab. Do not run `kubectl port-forward`.

## Image or app not serving

The shared image metadata identifies `bongodev/task-manager:latest` as Nginx on port **80**, but always verify the application has not been replaced/tag-updated:

```bash
sudo k3s crictl pull docker.io/bongodev/task-manager:latest
sudo k3s crictl inspecti docker.io/bongodev/task-manager:latest
sudo k3s kubectl -n k3s-lab describe pods
sudo k3s kubectl -n k3s-lab logs deployment/task-manager
```

If `/` returns non-200, update readiness/liveness probes in `manifests/task-manager.yaml`. For any stateful version of Task Manager, provide proper shared persistent storage before scaling.

## If scaling doesn't place one Pod per worker

Kubernetes scheduler is not required to distribute replicas evenly. `kubectl get pods -o wide` tells you actual node placement. Advanced lessons can use topology spread constraints / affinity / node selectors.

## If EC2 instances have been recreated

Record NEW private IPs; never reuse previously observed values unless AWS reassigned them. Join agents to NEW SERVER PRIVATE IP only. Check SG and inbound port first.
