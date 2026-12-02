# Day 02: Troubleshooting Log (`kubeadm init` & CNI)

Common issues when bootstrapping a single-node cluster on CentOS Stream 10 and how to fix them.

---

## 1. `[ERROR FileExisting-conntrack]: conntrack not found in system path`

**Cause:**
`conntrack-tools` is not installed by default on minimal CentOS Stream 10.

**Fix:**
```bash
sudo dnf install -y conntrack-tools
```

---

## 2. `[WARNING FileExisting-crictl]: crictl not found in system path`

**Cause:**
`cri-tools` is excluded in `/etc/yum.repos.d/kubernetes.repo` and not installed yet.

**Fix:**
```bash
sudo dnf install -y cri-tools --disableexcludes=kubernetes
```

---

## 3. Node Stays `NotReady` and `coredns` Pods Stay `Pending`

**Cause:**
No CNI network plugin has been applied yet after `kubeadm init`.

**Fix:**
Apply Flannel (matching `--pod-network-cidr=10.244.0.0/16`):
```bash
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
```
Then wait 30-60 seconds and check:
```bash
kubectl get nodes -o wide
kubectl get pods -A
```

---

## 4. Test Pod Stuck in `Pending` (`Untolerated taint: node-role.kubernetes.io/control-plane`)

**Cause:**
`kubeadm` taints the control-plane node by default so normal workloads do not schedule onto it.

**Fix (for single-node labs):**
```bash
kubectl taint nodes --all node-role.kubernetes.io/control-plane-
```

---

## 5. `The connection to the server localhost:8080 was refused`

**Cause:**
`~/.kube/config` was not copied from `/etc/kubernetes/admin.conf` yet.

**Fix:**
```bash
mkdir -p "$HOME/.kube"
sudo cp -i /etc/kubernetes/admin.conf "$HOME/.kube/config"
sudo chown "$(id -u):$(id -g)" "$HOME/.kube/config"
```

---

## 6. Firewalld Blocking API Server or Pod Networking (if `firewalld` is active)

If you see Pods failing to reach the API server or DNS timing out on CentOS Stream 10, check `firewalld`:
```bash
sudo systemctl status firewalld --no-pager
```
Either open required Kubernetes/Flannel ports (`6443/tcp`, `2379-2380/tcp`, `10250/tcp`, `8472/udp`) or adjust firewall rules for your lab network.

---

## 7. Resetting a Failed `kubeadm init`

If `kubeadm init` fails midway and you need to start clean:
```bash
sudo kubeadm reset -f
sudo rm -rf /etc/cni/net.d "$HOME/.kube/config"
```
