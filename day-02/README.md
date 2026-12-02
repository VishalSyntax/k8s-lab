# Day 02: Bootstrapping a Single-Node Cluster (`kubeadm init` & Flannel CNI)

On Day 1, I installed `kubeadm`, `kubelet`, and `kubectl` (`v1.37.3`) on CentOS Stream 10.  
On **Day 2**, I initialize the Kubernetes control plane, configure `kubectl` access, install a Pod network (Flannel CNI), untaint the control-plane node for single-node scheduling, and run my first Pod.

> A ready-to-run script is in [`init-cluster.sh`](./init-cluster.sh), and common Day 2 issues are documented in [`troubleshooting.md`](./troubleshooting.md).

---

## 1. Install Missing Preflight Packages (`conntrack-tools` & `cri-tools`)

Before running `kubeadm init`, install `conntrack-tools` (required by `kubeadm` preflight checks) and optionally `cri-tools` (`crictl`):

```bash
sudo dnf install -y conntrack-tools
sudo dnf install -y cri-tools --disableexcludes=kubernetes
```

Confirm swap is off and `containerd` is running:
```bash
sudo swapoff -a
swapon --show
sudo systemctl status containerd --no-pager
```

---

## 2. Initialize the Control Plane (`kubeadm init`)

Pass `--pod-network-cidr=10.244.0.0/16` so the cluster matches Flannel's default Pod CIDR:

```bash
sudo kubeadm init --pod-network-cidr=10.244.0.0/16
```

Wait until you see:
`Your Kubernetes control-plane has initialized successfully!`

---

## 3. Configure `kubectl` for Your User

Copy the generated admin kubeconfig to `~/.kube/config`:

```bash
mkdir -p "$HOME/.kube"
sudo cp -i /etc/kubernetes/admin.conf "$HOME/.kube/config"
sudo chown "$(id -u):$(id -g)" "$HOME/.kube/config"
```

Verify `kubectl` can now reach the API server:
```bash
kubectl version
kubectl get nodes
```
*(At this point, the node status will be `NotReady` because no CNI plugin is installed yet.)*

---

## 4. Install Flannel CNI (Pod Networking)

Apply the Flannel manifest:

```bash
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
```

Watch the control-plane and Flannel Pods come up:
```bash
kubectl get pods -A -w
```
Once `CoreDNS` and `kube-flannel-ds` Pods are `Running`, your node transitions from `NotReady` to **`Ready`**:
```bash
kubectl get nodes -o wide
```

---

## 5. Allow Scheduling Workloads on the Single Node

By default, `kubeadm` places a `NoSchedule` taint on control-plane nodes. Remove it so test Pods can run on your single-node lab:

```bash
kubectl taint nodes --all node-role.kubernetes.io/control-plane-
```

---

## 6. Run & Verify Your First Pod

```bash
kubectl run nginx --image=nginx --port=80
kubectl get pods -o wide
kubectl describe pod nginx
```

Verify the static control-plane components created by `kubeadm`:
```bash
kubectl get pods -n kube-system
kubectl cluster-info
```

Clean up the test Pod when done:
```bash
kubectl delete pod nginx
```

---

## Key Takeaways from Day 2
1. **`kubeadm init` starts the control plane (`kube-apiserver`, `etcd`, `kube-scheduler`, `kube-controller-manager`) as static Pods** under `/etc/kubernetes/manifests/`.
2. **A cluster is `NotReady` until a CNI plugin is installed** — CoreDNS also stays `Pending` without Pod networking.
3. **Single-node labs need the control-plane taint removed** (`node-role.kubernetes.io/control-plane-`) before user Pods will schedule.

**Next (Day 03):** Writing declarative Pod and Deployment YAML manifests.
