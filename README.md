# k8s-lab

Hands-on Kubernetes notes, installation scripts, and troubleshooting logs from my 30-day Kubernetes challenge on CentOS Stream 10.

## Lab Environment
- **OS:** CentOS Stream 10 (`x86_64`)
- **Kubernetes Version:** `v1.37.3` (`kubeadm`, `kubelet`, `kubectl`)
- **Container Runtime:** `containerd` (`2.2.6`)

## Progress Log

| Day | Topic | Notes & Scripts | Status |
|---|---|---|---|
| Day 01 | Kubernetes Installation (`kubeadm`, `kubelet`, `kubectl`), Basic Commands & Troubleshooting | [day-01](./day-01/README.md) | Done |
| Day 02 | Bootstrapping a Single-Node Cluster (`kubeadm init`, Flannel CNI & First Pod) | [day-02](./day-02/README.md) | Done |
| Day 03 | Pods & Declarative YAML Manifests | — | Upcoming |

---

## Repository Structure

```text
k8s-lab/
├── README.md
├── day-01/
│   ├── README.md
│   ├── install-k8s-centos10.sh
│   └── troubleshooting.md
└── day-02/
    ├── README.md
    ├── init-cluster.sh
    └── troubleshooting.md
```
