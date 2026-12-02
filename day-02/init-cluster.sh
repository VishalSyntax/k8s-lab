#!/usr/bin/env bash
set -euo pipefail

# Day 02: Bootstrap a single-node Kubernetes cluster on CentOS Stream 10 with kubeadm + Flannel

POD_CIDR="10.244.0.0/16"
FLANNEL_URL="https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml"

echo "[1/6] Installing conntrack-tools and cri-tools..."
sudo dnf install -y conntrack-tools
sudo dnf install -y cri-tools --disableexcludes=kubernetes

echo "[2/6] Ensuring swap is off and containerd is running..."
sudo swapoff -a
sudo systemctl enable --now containerd
sudo systemctl enable kubelet

echo "[3/6] Initializing Kubernetes control plane..."
sudo kubeadm init --pod-network-cidr="${POD_CIDR}"

echo "[4/6] Configuring kubectl for $(whoami)..."
mkdir -p "${HOME}/.kube"
sudo cp -i /etc/kubernetes/admin.conf "${HOME}/.kube/config"
sudo chown "$(id -u):$(id -g)" "${HOME}/.kube/config"

echo "[5/6] Installing Flannel CNI..."
kubectl apply -f "${FLANNEL_URL}"

echo "[6/6] Removing control-plane taint for single-node scheduling..."
kubectl taint nodes --all node-role.kubernetes.io/control-plane- || true

echo "Waiting for node to become Ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=180s

kubectl get nodes -o wide
kubectl get pods -A
