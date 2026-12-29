# Azure Virtual Network Manager Demo

Azure Virtual Network Manager (AVNM) demo showcasing centralized network topology management (hub-spoke + mesh) and security admin rules that override NSGs.

## Features

- **Multi-region hub-spoke topology** managed by AVNM (eastus2 + westus3)
- **Global mesh connectivity** for shared-services VNets across regions
- **Security admin rules** that centrally block high-risk ports (23, 445, 3389) regardless of local NSG permissiveness
- **Static and dynamic network groups** demonstrating both membership models
- **Azure Bastion** for secure VM access without public IPs

## Architecture

| Component | Details |
|---|---|
| Hub VNet | 10.0.0.0/16 (eastus2) with Bastion and management subnets |
| Spoke VNets | 5 spokes across eastus2 and westus3 (prod, dev, shared-services) |
| Connectivity | Hub-spoke for prod/dev, global mesh for shared-services |
| Security | AVNM admin rules override intentionally permissive NSGs |
| Compute | 5x B2s Ubuntu 24.04 VMs for connectivity testing |

## Prerequisites

- Azure subscription with Owner or Network Contributor role
- [Azure Developer CLI (azd)](https://learn.microsoft.com/azure/developer/azure-developer-cli/install-azd)
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli)

## Quickstart

```bash
azd init -t <this-repo-url>
azd env set AZURE_SSH_PUBLIC_KEY "$(cat ~/.ssh/id_ed25519.pub)"
azd up
```

You will be prompted for:
- **Environment name** — used for resource naming
- **VM admin username** — local administrator account for the demo VMs
- **VM admin SSH public key** — must meet Azure complexity requirements

## Cost Estimate

~$310/month when all resources are running. Deallocate VMs during non-demo periods to reduce costs.

## Clean Up

```bash
azd down --purge --force
```

## Demo Guide

See [demoguide/demoguide.md](demoguide/demoguide.md) for the full walkthrough with screenshots.
