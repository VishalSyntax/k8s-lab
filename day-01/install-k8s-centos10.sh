#!/usr/bin/env bash
set -euo pipefail

# Day 01: Install Kubernetes v1.37 (kubelet, kubeadm, kubectl) on CentOS Stream 10 / RHEL 10

K8S_MINOR="v1.37"

echo "[1/5] Disabling swap..."
sudo swapoff -a
sudo sed -i '/[[:space:]]swap[[:space:]]/ s/^/#/' /etc/fstab

echo "[2/5] Loading kernel modules and configuring sysctl..."
printf 'overlay\nbr_netfilter\n' | sudo tee /etc/modules-load.d/k8s.conf >/dev/null
sudo modprobe overlay
sudo modprobe br_netfilter

printf 'net.bridge.bridge-nf-call-iptables  = 1\nnet.bridge.bridge-nf-call-ip6tables = 1\nnet.ipv4.ip_forward                 = 1\n' | sudo tee /etc/sysctl.d/k8s.conf >/dev/null
sudo sysctl --system

echo "[3/5] Configuring containerd (CRI + SystemdCgroup)..."
if [ -f /etc/containerd/config.toml ] && [ ! -f /etc/containerd/config.toml.bak ]; then
  sudo cp /etc/containerd/config.toml /etc/containerd/config.toml.bak
fi
containerd config default | sudo tee /etc/containerd/config.toml >/dev/null
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl enable --now containerd

echo "[4/5] Adding Kubernetes ${K8S_MINOR} repository and installing packages..."
printf '%s\n' \
  '[kubernetes]' \
  'name=Kubernetes' \
  "baseurl=https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/rpm/" \
  'enabled=1' \
  'gpgcheck=1' \
  "gpgkey=https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/rpm/repodata/repomd.xml.key" \
  'exclude=kubelet kubeadm kubectl cri-tools kubernetes-cni' \
  | sudo tee /etc/yum.repos.d/kubernetes.repo >/dev/null

sudo dnf install -y kubelet kubeadm kubectl --disableexcludes=kubernetes
sudo systemctl enable --now kubelet

echo "[5/5] Verifying versions..."
kubeadm version
kubectl version --client
kubelet --version
