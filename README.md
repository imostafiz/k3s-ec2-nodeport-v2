# bongoDev — K3s Kubernetes on AWS EC2 (1 Server + 2 Workers)

**Version:** v2.0 · **Updated:** 2026-11-27 · **Application:** `docker.io/bongodev/task-manager:latest` · **Application port:** `80` · **Kubernetes NodePort:** `30080`.


## 1. Create & Configure AWS Security Groups BEFORE Creating EC2 Machines
```bash
Name: k3s-cluster-sg
VPC: Your AWS Default VPC
```


| Type | Port | Source | Purpose |
|---|---|---|---|
| SSH | 22 | My IP `/32` | SSH access for you only |
| Custom TCP | 6443 | `k3s-cluster-sg` | Kubernetes API |
| Custom UDP | 8472 | `k3s-cluster-sg` | Flannel networking |
| Custom TCP | 10250 | `k3s-cluster-sg` | Kubelet communication |
| Custom TCP | 30080 | `k3s-cluster-sg` | Internal NodePort access |
| **Custom TCP** | **30080** | `0.0.0.0/0` | **Allow anyone on the internet** |


## 2. Create three new EC2 instances under same VPC and attach the security group: k3s-cluster-sg during 3 EC2 machine creation

Choose Ubuntu Server 24.04 LTS, one instance for the K3s Server and two instances for agents. Use the **same VPC and routable subnets**, unique EC2 hostnames and an SSH key pair. Classroom sizing example: `t3.medium` Server, `t3.small` Workers and 20–30 GiB EBS per machine (verify current K3s resource requirements for your workloads). Nodes need internet egress (or suitable mirrors/NAT) to install K3s and pull container images.



## 3. Install the K3s Server — SERVER ONLY

SSH from laptop to the **Server's public IP** (or use SSM/your private-access method):

```bash
ssh -i my-key.pem ubuntu@SERVER_PUBLIC_IP
```

Run these **on K3s Server** (replace paths only if your ZIP is not yet on the server; you may use the explicit commands below directly):

```bash
sudo apt update
sudo apt install -y curl ca-certificates unzip netcat-openbsd
sudo swapoff -a
curl -sfL https://get.k3s.io | sh -
sudo systemctl is-active k3s
sudo k3s kubectl get nodes -o wide
```

Expect one `Ready` server node. To use a script, upload/extract the ZIP (step 7) first, then run `bash scripts/01-install-server.sh` instead of the manual installation commands above (do not run both).

Get your join token **on SERVER only**:

```bash
sudo cat /var/lib/rancher/k3s/server/node-token
```

Copy the full token privately. It may be long; do not invent or shorten it. Store it only where needed.

## 4. Install Worker 1 — WORKER 1 ONLY

SSH to Worker 1 using its public IP, Session Manager, or a private-access route. Do not install the server process on Workers.

```bash
sudo apt update
sudo apt install -y curl ca-certificates netcat-openbsd
sudo swapoff -a
export K3S_URL="https://SERVER_PRIVATE_IP:6443"
# Replace SERVER_PRIVATE_IP with actual new server private IPv4
```

**Before entering your token**, make sure the private address is reachable:

```bash
curl -k --connect-timeout 5 --max-time 10 "${K3S_URL}/cacerts" | head -c 120
echo
```

A **connection timeout means fix AWS SG/routes first**. If it succeeds, you'll see certificate bytes; using `-k` here is for this preliminary transport check only—K3s performs its own secure token/CA validation when joining.

Paste the token at the prompt below. **It is hidden while you type/paste and Enter submits it.** `echo` and `export K3S_TOKEN` are two separate commands:

```bash
read -rsp "K3s token (paste, press Enter): " K3S_TOKEN
echo
export K3S_TOKEN
curl -sfL https://get.k3s.io | sh -
sudo systemctl is-active k3s-agent
unset K3S_TOKEN K3S_URL
```

Or, after transferring the ZIP to the Worker, just run **`bash scripts/02-join-worker.sh`**; it prompts privately for the server private IP and token, and verifies port 6443 before installing.

**IMPORTANT:** `read` stores a shell variable; the installer sees it only after `export K3S_TOKEN`. The installer persists the agent configuration into root-protected files. `unset` only clears the variable from your shell, **not** the running K3s service. Do not show the token or the full `.service.env` file.

## 5. Install Worker 2 — WORKER 2 ONLY

Repeat **the exact Worker 1 procedure** on the second instance, using the **same K3s Server private IP and same server token**. Never enter a worker's own IP into `K3S_URL`. This is a separate agent installation on a different machine.

## 6. Verify three nodes — SERVER ONLY

```bash
sudo k3s kubectl get nodes -o wide
sudo k3s kubectl get pods -A -o wide
```

Expect **Server, Worker 1, Worker 2** showing `Ready` (3 nodes). K3s server runs a kubelet/agent by default, so application Pods may also be scheduled on the Server. Worker installations don't automatically get an admin kubeconfig, so **`sudo k3s kubectl get nodes` on a Worker may fall back to `localhost:8080`**; do this on the Server. On a Worker, use `sudo systemctl status k3s-agent --no-pager -l` and `sudo journalctl -u k3s-agent -n 40 --no-pager -l` instead.

## 7. Transfer the lab ZIP and deploy Task Manager — SERVER ONLY

On **LAPTOP** (download the ZIP from the chat, run from its directory):

```bash
scp -i my-key.pem bongoDev-K3s-EC2-NodePort-Lab-v2.zip ubuntu@SERVER_PUBLIC_IP:~/
```

Back on **SERVER**:

```bash
sudo apt install -y unzip
unzip bongoDev-K3s-EC2-NodePort-Lab-v2.zip
cd bongoDev-K3s-EC2-NodePort-Lab-v2
bash scripts/03-verify-cluster.sh
bash scripts/04-deploy.sh
```

Equivalent manual deployment:

```bash
sudo k3s kubectl apply -f manifests/task-manager.yaml
sudo k3s kubectl -n k3s-lab rollout status deployment/task-manager --timeout=180s
sudo k3s kubectl -n k3s-lab get pods,svc -o wide
```

The manifest deploys 1 replica of `bongodev/task-manager:latest` via an Nginx container listening on **port 80**, plus an always-on Kubernetes Service **`type: NodePort` / `nodePort: 30080` / `externalTrafficPolicy: Cluster`**. No manually maintained `port-forward` process. Readiness and liveness probes target `/`; if your image changes later, update the probes accordingly. `latest` is convenient for a lesson, but production images should be pinned by immutable digest.

## 8. Test the app via ALL THREE NODE IPs — NO PORT FORWARD

On the **SERVER**, replace these variables with the new EC2 **PRIVATE IPs**:

```bash
export SERVER_PRIVATE_IP="172.31.36.186"    # EXAMPLE OLD IP: replace after recreation
export WORKER1_PRIVATE_IP="172.31.40.178"  # EXAMPLE OLD IP: replace after recreation
export WORKER2_PRIVATE_IP="172.31.44.56"   # EXAMPLE OLD IP: replace after recreation
bash scripts/05-test-nodeports.sh
```

Or test manually (using actual new IPs):

```bash
curl -I http://SERVER_PRIVATE_IP:30080/
curl -I http://WORKER1_PRIVATE_IP:30080/
curl -I http://WORKER2_PRIVATE_IP:30080/
```

The Kubernetes Service routes requests to available Pods even when the Pod isn't on the node you contacted. All nodes can receive traffic through port 30080 when network access and Service proxying work. If one call fails, see `TROUBLESHOOTING.md`.

**From your laptop's browser:**

- If the Server has a public IP: `http://SERVER_PUBLIC_IP:30080`
- If Worker 1 has a public IP: `http://WORKER1_PUBLIC_IP:30080`
- If Worker 2 has a public IP: `http://WORKER2_PUBLIC_IP:30080`

Each public-IP test requires that node to have a reachable public address and a TCP 30080 inbound rule restricted to your laptop public IP `/32`. Workers without public IPs **cannot be browsed directly from the public Internet**; from within the VPC, their **private** IP:30080 works. A public load balancer or VPN is an alternative.

## 9. Hands-on exercises — SERVER ONLY

**Architecture:**

```bash
sudo k3s kubectl get nodes -o wide
sudo k3s kubectl -n kube-system get pods -o wide
sudo k3s kubectl -n k3s-lab get deploy,rs,pods,svc -o wide
sudo k3s kubectl -n k3s-lab describe deployment task-manager
```

**Self-healing (test data only):**

```bash
sudo k3s kubectl -n k3s-lab get pods -w
# in SECOND SERVER terminal:
sudo k3s kubectl -n k3s-lab get pods
sudo k3s kubectl -n k3s-lab delete pod ACTUAL_POD_NAME
```

**Scaling:** The `task-manager` image may store task state in local browser/client files. Test with disposable data. For reliable independent replicas, use the included stateless Nginx example:

```bash
sudo k3s kubectl apply -f manifests/stateless-nginx-demo.yaml
sudo k3s kubectl -n k3s-lab scale deployment/nginx-demo --replicas=5
sudo k3s kubectl -n k3s-lab get pods -o wide
sudo k3s kubectl -n k3s-lab delete deployment nginx-demo
```

**Try Deployment scaling of Task Manager only if its state model permits it:**

```bash
sudo k3s kubectl -n k3s-lab scale deployment/task-manager --replicas=3
sudo k3s kubectl -n k3s-lab get pods -o wide
sudo k3s kubectl -n k3s-lab scale deployment/task-manager --replicas=1
```

**Troubleshooting:**

```bash
sudo k3s kubectl -n k3s-lab get events --sort-by=.lastTimestamp
sudo k3s kubectl -n k3s-lab logs deployment/task-manager --tail=80
sudo k3s kubectl -n k3s-lab describe svc task-manager
sudo k3s kubectl -n k3s-lab get endpointslices -l kubernetes.io/service-name=task-manager
```

## 10. Clean up the app without removing K3s

```bash
bash scripts/06-cleanup-app.sh
```

You will be asked to type `DELETE-LAB`. This deletes only the `k3s-lab` Namespace and its resources. Stop or terminate EC2 instances separately when no longer needed to avoid costs.

## Official references

- https://docs.k3s.io/quick-start
- https://docs.k3s.io/installation/requirements
- https://docs.k3s.io/cli/token
- https://kubernetes.io/docs/concepts/services-networking/service/
