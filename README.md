# infra

Infrastructure as code for **Just-a-Lab**, a fictional company built from scratch on a home KVM host.

This repo provisions the virtual machines that run the company's Kubernetes (k3s) cluster.

## Architecture

| Node | Role | vCPU | RAM | Disk | IP |
|---|---|---|---|---|---|
| `k3s-cp-1` | k3s control plane | 2 | 4 GB | 40 GB | 10.10.10.10 |
| `k3s-w-1` | k3s worker | 4 | 8 GB | 60 GB | 10.10.10.11 |
| `k3s-w-2` | k3s worker | 4 | 8 GB | 60 GB | 10.10.10.12 |

- **Hypervisor:** KVM + libvirt on Ubuntu
- **Provisioning:** OpenTofu with the `dmacvicar/libvirt` provider
- **Configuration:** Ansible (package upgrades, timezone, k3s and Longhorn prerequisites)
- **OS:** Ubuntu 24.04 LTS cloud image, configured with cloud-init
- **Network:** private NAT network `10.10.10.0/24` with internal DNS (`*.justalab.lan`)
- **Disks:** thin-provisioned qcow2 volumes on top of a shared base image

## Layout

```
tofu/
├── versions.tf          # OpenTofu and provider versions
├── variables.tf         # Inputs: nodes, network, image, SSH key
├── main.tf              # Pool, network, volumes, cloud-init and VMs
├── outputs.tf           # Node IPs and SSH commands
└── templates/           # cloud-init user-data and network-config
ansible/
├── ansible.cfg          # Defaults: inventory, SSH user and key
├── requirements.yml     # Ansible collections
├── inventory/
│   ├── hosts.yml        # k3s_server and k3s_agents groups
│   └── group_vars/      # Timezone and base packages
├── playbooks/
│   ├── ping.yml         # Connectivity check
│   └── site.yml         # Full node configuration
└── roles/
    ├── common/          # Upgrades, base packages, timezone, reboot if needed
    └── k3s_prereqs/     # Swap off, kernel modules, sysctl, Longhorn deps
```

## Requirements

- KVM/libvirt running on the host (`virsh list --all` works without sudo)
- AppArmor allowing QEMU to read `/var/lib/libvirt/images/**`, needed for disks backed by a shared base image ([how](https://github.com/just-a-lab/docs/blob/main/runbooks/host-setup.md#4-install-kvm-and-libvirt))
- [OpenTofu](https://opentofu.org) >= 1.6
- `mkisofs` (package `genisoimage`) to build the cloud-init disks
- An SSH key for the lab: `ssh-keygen -t ed25519 -f ~/.ssh/justalab_ed25519`
- Ansible (`sudo apt install -y ansible`)

## Usage

### 1. Create the VMs

```bash
cd tofu
tofu init
tofu plan
tofu apply
tofu output ssh_commands
```

### 2. Configure the nodes

```bash
cd ansible
ansible-galaxy collection install -r requirements.yml
ansible-playbook playbooks/ping.yml
ansible-playbook playbooks/site.yml
```

Playbooks are idempotent: running them again only changes what drifted.

### Rebuild from scratch

```bash
tofu destroy
tofu apply
```

## Troubleshooting

Known errors and fixes (AppArmor *Permission denied*, VMs that "already exist" after a failed apply) are in the [docs troubleshooting log](https://github.com/just-a-lab/docs/blob/main/troubleshooting.md).

## Roadmap

- [x] VMs, network and storage as code
- [x] Node configuration with Ansible
- [ ] k3s cluster (1 control plane + 2 workers)
- [ ] MetalLB, Traefik and Longhorn
