# Day 01: Installing Kubernetes (`kubeadm`, `kubelet`, `kubectl`) & Basic Commands

Today marks **Day 1** of my **30-Day Kubernetes Challenge**.  
Instead of jumping straight to managed clusters, I installed the core Kubernetes node components manually on **CentOS Stream 10** (`Kubernetes v1.37.3`) to understand what runs under the hood.

---

## 1. Core Components Installed Today

| Tool | Role | Where It Runs |
|---|---|---|
| **`kubeadm`** | Bootstraps, joins, and upgrades Kubernetes clusters (`kubeadm init`, `kubeadm join`, `kubeadm upgrade`) | Run manually during cluster setup/upgrades |
| **`kubelet`** | Node agent that watches Pod specs from the API server and runs containers via `containerd` | Runs continuously as a `systemd` service on every node |
| **`kubectl`** | CLI client used to inspect and manage cluster resources | Run from your workstation or control-plane node |

---

## 2. Installation Steps (CentOS Stream 10 / RHEL 10)

> A ready-to-run script is available in [`install-k8s-centos10.sh`](./install-k8s-centos10.sh), and setup issues encountered on CentOS Stream 10 are documented in [`troubleshooting.md`](./troubleshooting.md).

### Step 1: Disable Swap
`kubelet` expects swap to be turned off by default:
```bash
sudo swapoff -a
sudo sed -i '/[[:space:]]swap[[:space:]]/ s/^/#/' /etc/fstab
```

### Step 2: Load Kernel Modules & Configure `sysctl`
Enable `overlay` and `br_netfilter`, and allow bridged traffic and IP forwarding:
```bash
printf 'overlay\nbr_netfilter\n' | sudo tee /etc/modules-load.d/k8s.conf
sudo modprobe overlay
sudo modprobe br_netfilter

printf 'net.bridge.bridge-nf-call-iptables  = 1\nnet.bridge.bridge-nf-call-ip6tables = 1\nnet.ipv4.ip_forward                 = 1\n' | sudo tee /etc/sysctl.d/k8s.conf
sudo sysctl --system
```

### Step 3: Configure `containerd` (CRI + systemd Cgroups)
On Docker CE's `containerd.io` package, CRI is disabled by default (`disabled_plugins = ["cri"]`). Regenerate the default config and enable `SystemdCgroup = true`:
```bash
sudo cp -n /etc/containerd/config.toml /etc/containerd/config.toml.bak
containerd config default | sudo tee /etc/containerd/config.toml >/dev/null
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl enable --now containerd
```

### Step 4: Add Kubernetes `v1.37` Repository & Install Packages
```bash
printf '%s\n' \
  '[kubernetes]' \
  'name=Kubernetes' \
  'baseurl=https://pkgs.k8s.io/core:/stable:/v1.37/rpm/' \
  'enabled=1' \
  'gpgcheck=1' \
  'gpgkey=https://pkgs.k8s.io/core:/stable:/v1.37/rpm/repodata/repomd.xml.key' \
  'exclude=kubelet kubeadm kubectl cri-tools kubernetes-cni' \
  | sudo tee /etc/yum.repos.d/kubernetes.repo

sudo dnf install -y kubelet kubeadm kubectl --disableexcludes=kubernetes
sudo systemctl enable --now kubelet
```

---

## 3. Verifying the Installation

```bash
kubeadm version
kubectl version --client
kubelet --version
```

Example output on this machine:
- `kubeadm`: `v1.37.3`
- `kubectl` Client Version: `v1.37.3` (Kustomize `v5.8.1`)
- `kubelet`: `Kubernetes v1.37.3`

> **Tip:** Before you initialize a cluster with `kubeadm init`, always pass `--client` to `kubectl version` (`kubectl version --client`). Plain `kubectl version` tries to connect to an API server at `localhost:8080`.
> Also, `kubelet` will stay in a restart/waiting loop until `kubeadm init` or `kubeadm join` provides its config — that is normal!

---

## 4. Basic Commands Learned Today

### Checking Tools & Services (Works Before Cluster Init)
```bash
# Check installed versions
kubectl version --client
kubeadm version
kubelet --version

# Check container runtime & kubelet systemd status
systemctl status containerd
systemctl status kubelet

# List control-plane container images kubeadm will pull
kubeadm config images list

# View kubeconfig settings (empty until cluster init)
kubectl config view

# Built-in CLI help
kubectl --help
kubectl create --help
```

### First `kubectl` Commands (Once a Cluster Is Running)
```bash
# Inspect cluster info and nodes
kubectl cluster-info
kubectl get nodes -o wide

# List namespaces and pods across all namespaces
kubectl get namespaces
kubectl get pods -A

# Inspect Kubernetes API resource types & documentation
kubectl api-resources
kubectl explain pod
kubectl explain pod.spec.containers

# Create and inspect a test Pod (imperative vs dry-run YAML)
kubectl run nginx --image=nginx --dry-run=client -o yaml
kubectl run nginx --image=nginx
kubectl get pods
kubectl describe pod nginx
kubectl logs nginx
kubectl delete pod nginx
```

---

## 5. Key Lessons from Day 1
1. **`containerd` needs CRI enabled and `SystemdCgroup = true`** — otherwise `kubeadm` / `kubelet` cannot manage containers cleanly.
2. **Swap must be disabled** for default `kubelet` operation.
3. **`kubeadm` bootstraps, `kubelet` runs Pods, and `kubectl` talks to the API server.**
4. **Real debugging beats copy-pasting:** checking `/etc/containerd/config.toml`, `/etc/sysctl.d/k8s.conf`, and repo files caught small setup issues early.

**Next (Day 02):** Initializing the control plane with `kubeadm init` and installing a CNI network plugin.
