# Product: K3OS Kernel

A custom Linux kernel tailored for K3OS — a lightweight Kubernetes operating system. Based on the Ubuntu kernel (Linux 7.0), it strips unnecessary features to produce a minimal, stable kernel optimized for container workloads on AMD64 and ARM64 hardware.

## Target Use Case

Running Kubernetes clusters on commodity x86_64 hardware and ARM64 single-board computers (Raspberry Pi 4/5, Rockchip boards).

## Key Capabilities

- Cgroup v2, Namespaces, OverlayFS, SquashFS for container primitives
- Netfilter (IPTables/NFTables), Bridge, VXLAN for Kubernetes networking
- USB Storage, NVMe, GPU (V3D), MMC drivers for target hardware
- Multi-architecture support: AMD64 and ARM64

## Stakeholders

- K3OS developers iterating on kernel configs
- Cluster operators needing stable container-ready kernels
- Edge/SBC users needing hardware-specific driver support
