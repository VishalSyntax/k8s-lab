# Day 01: Troubleshooting Log (CentOS Stream 10)

Issues encountered while installing Kubernetes `v1.37.3` (`kubeadm`, `kubelet`, `kubectl`) on CentOS Stream 10 and how each was resolved.

---

## 1. `kubectl: command not found` / `unable to verify`

**Symptom:**
Running `kubectl` or `kubelet --version` failed with `command not found`, and `rpm -q kubectl kubeadm kubelet` reported none of the packages were installed.

**Cause:**
The `kubernetes.repo` creation and `dnf install` steps had not completed yet (an earlier `cat <<'EOF'` paste had leading spaces before `EOF`, causing bash to wait inside the heredoc instead of executing `dnf install`).

**Fix:**
Used `printf ... | sudo tee ...` instead of `cat <<'EOF'` to avoid heredoc indentation issues when copy-pasting.

---

## 2. `modprobe: FATAL: Module br_netfilte not found`

**Symptom:**
```text
modprobe: FATAL: Module br_netfilte not found in directory /lib/modules/6.12.0-248.el10.x86_64
```

**Cause:**
Typo in the module name (`br_netfilte` missing the trailing `r`).

**Fix:**
Verified the module exists with `modinfo br_netfilter` and loaded it properly:
```bash
sudo modprobe br_netfilter
```

---

## 3. Stray `EOF` in `/etc/sysctl.d/k8s.conf`

**Symptom:**
`/etc/sysctl.d/k8s.conf` contained leading spaces and a trailing `EOF` line from an interrupted heredoc.

**Fix:**
Overwrote `/etc/sysctl.d/k8s.conf` cleanly and reloaded sysctl settings:
```bash
printf 'net.bridge.bridge-nf-call-iptables  = 1\nnet.bridge.bridge-nf-call-ip6tables = 1\nnet.ipv4.ip_forward                 = 1\n' | sudo tee /etc/sysctl.d/k8s.conf
sudo sysctl --system
```

---

## 4. `No match for argument: kubelet kubeadm kubectl`

**Symptom:**
```text
No match for argument: kubelet
No match for argument: kubeadm
No match for argument: kubectl
Error: Unable to find a match: kubelet kubeadm kubectl
Failed to enable unit: Unit kubelet.service does not exist
```

**Cause:**
`/etc/yum.repos.d/kubernetes.repo` existed as a **0-byte (empty) file**, so `dnf` had no Kubernetes repository configured.

**Fix:**
Populated `/etc/yum.repos.d/kubernetes.repo` for `v1.37` and re-ran `dnf install`:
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

## 5. `containerd` Has CRI Disabled by Default

**Symptom:**
`/etc/containerd/config.toml` from `containerd.io` (`2.2.6`) shipped with:
```toml
disabled_plugins = ["cri"]
```
and `SystemdCgroup` was not enabled.

**Fix:**
Backed up the original file, generated the default `version = 3` config, enabled `SystemdCgroup = true`, and restarted `containerd`:
```bash
sudo cp -n /etc/containerd/config.toml /etc/containerd/config.toml.bak
containerd config default | sudo tee /etc/containerd/config.toml >/dev/null
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl enable --now containerd
```

---

## 6. `kubectl version` Fails Before Cluster Initialization

**Symptom:**
Running `kubectl version` before `kubeadm init` tries to contact an API server at `localhost:8080` and fails.

**Fix:**
Verify the client binary with `--client`:
```bash
kubectl version --client
```

---

## 7. Swap vs. Hibernation Conflict

**Symptom:**
`kubelet` requires swap disabled by default (`swapoff -a` + commenting swap in `/etc/fstab`), while `systemctl hibernate` relies on swap.

**Note:**
Keep swap disabled while running a Kubernetes node (`kubelet`), unless `kubelet` is explicitly configured with `failSwapOn: false`.
