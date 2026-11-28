# Architecture — 3 Ubuntu EC2 instances

```text
                   Laptop browser (optional public IP:30080)
                         |      |       |
               AWS Security Group: TCP 30080 from YOUR_IP/32
                         |      |       |
           +-------------+------+-------+-------------+
           |             AWS VPC, private subnet routes |
           |                                           |
  Server (K3s server)     Worker 1          Worker 2
  API Server:6443         K3s agent         K3s agent
  Controllers/Scheduler   kubelet/containerd kubelet/containerd
  kubelet/containerd       NodePort:30080    NodePort:30080
  NodePort:30080
           |                 |                |
           +------ Kubernetes Service task-manager ----+
                               |
                       Ready backend Pod(s)
                       Nginx listens :80
```

`externalTrafficPolicy: Cluster` enables NodePort traffic to reach ready backends across nodes; it is not limited to Pod-local nodes. K3s embeds its own control-plane functionality. Cloud EC2 public IPs are NAT addresses; OS network interface generally has private IPs, and EC2 Security Groups govern inbound public traffic. Test internal traffic with each **private** node address and browsers with actual **public** addresses only when assigned. NodePort is persistent across terminal sessions, unlike `kubectl port-forward`.
