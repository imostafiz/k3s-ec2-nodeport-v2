# Student Worksheet — K3s EC2 and NodePort

Name: ______________________ Date: _______________

## Checklist

- [ ] Launch Server and two Workers; write down actual private IPs.
- [ ] Confirm private routing and AWS self-referencing Security Group rules.
- [ ] Install K3s Server, obtain join token privately, and join BOTH agents.
- [ ] Run `sudo k3s kubectl get nodes -o wide` on SERVER: capture 3 Ready nodes.
- [ ] Deploy `bongodev/task-manager` from `manifests/task-manager.yaml`.
- [ ] Record Pod name and hosting Node.
- [ ] Verify Service type NodePort, port 30080.
- [ ] Curl all 3 **private** Node IPs on port 30080 from Server.
- [ ] If public IPs available, test external browser from approved laptop IP.
- [ ] Delete a disposable Pod and observe the replacement.
- [ ] Scale the separate stateless Nginx demo to 5 and observe placement.
- [ ] Delete lab namespace without uninstalling the cluster.

## My observations

Server IP: __________ Worker 1 IP: __________ Worker 2 IP: __________

Pod node before deletion: __________; after deletion: __________

What component picked the Node? __________________________

What maintained the replica count? ________________________

If the Pod only runs on Worker 1, why does Worker 2:30080 respond? ________________________
