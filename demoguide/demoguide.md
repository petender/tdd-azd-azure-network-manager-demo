# Azure Virtual Network Manager — Demo Guide

> **Duration**: 25–35 minutes | **Audience**: IT Pros & Network Administrators

> [!WARNING]
> Screenshot set from the previous run likely captured the wrong Azure Portal blade multiple times.
> Re-capture with the strict validator script before using this guide live.

## Screenshot Refresh (Required)

From `generated-scenarios/azure-network-manager-demo` run:

```bash
npm install
npm run portal-login
npm run capture-portal-screenshots
```

If tenant policies keep breaking persistent login, use guided manual mode:

```bash
npm run capture-portal-screenshots-manual
```

This mode opens Edge and walks through all required screenshot filenames one by one.
Use `ENTER` to capture, `s` to skip, and `q` to stop.

The new capture flow validates expected blade text for each target and fails fast if a screenshot
does not match the intended resource view.

Quick quality check after capture:

```powershell
Get-ChildItem .\demoguide\images\*.png |
   Select-Object Name, Length |
   Sort-Object Length
```

If most files have almost identical sizes, stop and rerun capture.

## Pre-Demo Checklist

- [ ] Deployment completed via `azd up` (resource group `rg-netmgr-demo-*` exists)
- [ ] Azure Portal access with sufficient permissions
- [ ] Screenshots refreshed via `npm run capture-portal-screenshots`
- [ ] Azure Bastion accessible from hub VNet
- [ ] Notepad/terminal ready for connectivity tests

## Demo Story Arc

| Phase | Focus | Key Takeaway |
|---|---|---|
| 1. The Problem | Manual peering complexity | N×(N-1)/2 peerings don't scale |
| 2. Introduce AVNM | Network Manager overview | Single control plane for network topology |
| 3. Network Groups | Static & dynamic membership | Organize VNets without manual peering |
| 4. Connectivity Configs | Hub-spoke + mesh | Topology-as-code, applied at scale |
| 5. Security Admin Rules | Centralized deny rules | Override NSGs — enforce guardrails globally |
| 6. Cross-Region | Global mesh | Multi-region without VPN gateways |
| 7. Deployment Workflow | Commit & deploy | Safe rollout with region-scoped commits |

---

## Phase 1: The Problem (3 min)

### Talking Points

> "In a traditional Azure environment, if you have 7 VNets and want full connectivity, you need to manually create and manage 21 VNet peerings. Each peering is a separate resource, independently configured, and has no central governance."

> "Now add NSGs — each VNet has its own rules. A developer can add an 'Allow All' rule on their NSG, and there's nothing stopping traffic from flowing through. There's no central override."

### Portal Navigation

1. **Resource Group** → Open `rg-netmgr-demo-*`
2. Show the **7 VNets** across two regions
3. Click any VNet → **Peerings** → Notice: no manual peerings exist
4. Point out: "These VNets have NO manual peerings, yet they'll communicate — that's AVNM"

![Resource Group Overview showing 7 VNets](images/01-resource-group-overview.png)

---

## Phase 2: Introduce Azure Virtual Network Manager (3 min)

### Portal Navigation

1. Search **"Network Manager"** in the portal search bar
2. Open **avnm-netmgr-demo**

![Network Manager Overview](images/02-network-manager-overview.png)

### Talking Points

> "Azure Virtual Network Manager is a management service that lets you group, configure, deploy, and manage virtual networks at scale across subscriptions and regions."

**Key properties to highlight:**

| Property | Value | Significance |
|---|---|---|
| Scope | Subscription | Can manage all VNets in the subscription |
| Features | Connectivity + SecurityAdmin | Both topology and policy |
| Regions | eastus2, westus3 | Multi-region from a single instance |

> "Notice the two scope accesses: **Connectivity** lets us define how VNets talk to each other. **Security Admin** lets us enforce deny rules that even NSG 'Allow' rules can't override."

---

## Phase 3: Network Groups (5 min)

### Portal Navigation

1. In the Network Manager blade → **Network groups**
2. Show the three groups:
   - `ng-prod` — Production VNets (static membership)
   - `ng-dev` — Development VNets (static membership)
   - `ng-shared-services` — Shared services (dynamic/tag-based membership)

![Network Groups](images/03-network-groups.png)

### Demo: Static Membership

1. Click **ng-prod** → **Group members**
2. Show the two statically assigned VNets: `vnet-spoke-prod-eastus2`, `vnet-spoke-prod-westus3`
3. Explain: "Static membership means we explicitly added these VNets. Good for critical workloads where you want precise control."

![Production Network Group Members](images/04-network-group-prod-members.png)

### Demo: Dynamic Membership (Tag-Based)

1. Click **ng-shared-services** → **Group members**
2. Show the members and navigate to one VNet's tags
3. Show the tag: `NetworkGroup = shared-services`

![Shared Services Dynamic Membership](images/05-network-group-shared-dynamic.png)

### Talking Points

> "Dynamic membership is simulated by static members in this template; create the Azure Policy assignment in the portal if you want live tag-based membership. Any VNet tagged with `NetworkGroup=shared-services` automatically joins this group. Deploy a new shared-services VNet, tag it correctly, and it's instantly part of your managed topology — zero manual peering required."

> "This is powerful for landing zones: as new workloads get deployed, they automatically inherit the correct network topology and security policies."

---

## Phase 4: Connectivity Configurations (7 min)

### Portal Navigation

1. Network Manager → **Connectivity configurations**
2. Show both configurations

![Connectivity Configurations](images/06-connectivity-configurations.png)

### Demo: Hub-and-Spoke (`cc-hub-spoke`)

1. Click **cc-hub-spoke**
2. Highlight:
   - **Topology**: Hub-and-Spoke
   - **Hub**: `vnet-hub-eastus2`
   - **Spoke groups**: `ng-prod`, `ng-dev`
   - **Global**: Yes (cross-region spokes connect to eastus2 hub)
   - **Direct connectivity between spokes**: No (must traverse hub)

### Talking Points

![Hub-and-Spoke Configuration](images/07-connectivity-hub-spoke.png)

> "With one configuration, we've connected all prod and dev VNets to our hub. No manual peerings. If we add a VNet to the prod network group tomorrow, it automatically gets hub connectivity."

> "Notice 'isGlobal: True' — this means the prod VNet in West US 3 connects to our East US 2 hub without needing a VPN gateway. AVNM handles cross-region peering seamlessly."

### Demo: Global Mesh (`cc-mesh-shared`)

1. Click **cc-mesh-shared**
2. Highlight:
   - **Topology**: Mesh
   - **Group**: `ng-shared-services`
   - **Global**: Yes (cross-region mesh)
   - **Direct connectivity**: Every member talks directly to every other member

### Talking Points

![Global Mesh Configuration](images/08-connectivity-mesh-shared.png)

> "For shared services — think DNS, monitoring, identity — we want direct connectivity between all VNets without routing through a hub. A global mesh gives us that."

> "The shared-services VNet in East US 2 and the one in West US 3 are directly connected in the configuration. Live cross-region behavior requires committing/deploying the configurations; they are not automatically deployed by this template."

### Connectivity Validation (Live Demo)

1. **Portal** → VMs → Select `vm-prod-eastus2`
2. **Connect via Bastion** (from the hub VNet)

![Bastion Connect](images/14-bastion-connect.png)

3. Run connectivity test:

```bash
# Test connectivity to shared-services VM (same region, through hub)
ping 10.3.1.4 -c 3

# Test connectivity to prod VM in west region (cross-region via AVNM)
ping 10.5.1.4 -c 3

# Test connectivity to dev VM (same region, through hub)
ping 10.2.1.4 -c 3
```

> "All three succeed — yet we created ZERO manual VNet peerings. AVNM manages all the underlying peering infrastructure for us."

---

## Phase 5: Security Admin Rules (7 min)

### Portal Navigation

1. Network Manager → **Security admin configurations**
2. Click **sa-deny-highrisk**

![Security Admin Configurations](images/09-security-admin-configurations.png)

### Demo: Rule Collection & Rules

1. Show rule collection: **rc-deny-highrisk-inbound**
2. Applied to: All three network groups (ng-prod, ng-dev, ng-shared-services)
3. Show individual rules:

| Rule | Port | Protocol | Action | Priority |
|---|---|---|---|---|
| DenyTelnetInbound | 23 | TCP | Deny | 100 |
| DenySMBInbound | 445 | TCP | Deny | 110 |
| DenyRDPFromInternet | 3389 | TCP | Deny | 120 |

![Security Admin Rules](images/10-security-admin-rules.png)

### Talking Points — The Key Differentiator

> "Here's what makes Security Admin Rules different from NSGs: these rules are evaluated BEFORE NSGs. Even if a developer adds an NSG rule that says 'Allow RDP from Internet', our AVNM security admin rule denies it first."

> "This is the network equivalent of Azure Policy's 'Deny' effect — centralized guardrails that local teams cannot override."

### Demo: Show NSG Has Allow Rule (Then AVNM Blocks It)

1. Navigate to **NSG** → `nsg-workload-eastus2` → **Inbound security rules**
2. Show that the NSG has permissive rules (Allow RDP, etc.)

![NSG Permissive Rules](images/11-nsg-permissive-rules.png)

3. Navigate to a VM → **Networking** → **Effective security rules**
4. Point out: "Notice the AVNM admin rules appear with higher priority than NSG rules"

### Talking Points

> "In practice, your security team defines AVNM security admin rules as non-negotiable guardrails. Workload teams can still manage their NSGs for application-specific micro-segmentation, but they can never open high-risk ports to the internet."

---

## Phase 6: Cross-Region Demonstration (3 min)

### Portal Navigation

1. Navigate to the **Network Manager topology view** (if available) or show VNets in both regions

![Cross-Region VNets](images/12-cross-region-vnets.png)

### Talking Points

> "We deployed resources in East US 2 and West US 3. Our AVNM connectivity configurations work globally — the shared-services mesh spans both regions."

> "Traditional approach would require either VNet peering (manual, per-pair) or VPN Gateway ($140+/month per gateway). AVNM global mesh handles this natively."

### Connectivity Validation

Via Bastion to `vm-shared-eastus2`:

```bash
# Cross-region mesh connectivity test
ping 10.4.1.4 -c 3
```

> "Direct cross-region connectivity through AVNM mesh — no gateways, no manual peering, no route tables."

---

## Phase 7: Deployment Workflow (3 min)

### Portal Navigation

1. Network Manager → **Deployments**
2. Show the deployed configurations per region

![AVNM Deployments](images/13-avnm-deployments.png)

### Talking Points

> "AVNM uses a commit-based deployment model. This template creates the configurations but does not automate the regional commit/deployment operation. You create configurations, then explicitly deploy them to specific regions. This gives you a staged rollout capability."

> "You can deploy the hub-spoke config to East US 2 first, validate it works, then extend to West US 3. If something goes wrong, you can roll back by deploying the previous configuration."

**Key deployment details:**
- Configurations are deployed per-region
- Multiple configurations can be deployed together
- Goal state model — redeploy to update
- Undeploy to remove configurations

---

## Summary & Key Differentiators

| Capability | Traditional Approach | With AVNM |
|---|---|---|
| Hub-spoke topology | Manual VNet peerings (2 per spoke) | One connectivity configuration |
| Mesh topology | N×(N-1)/2 manual peerings | One connectivity configuration |
| Cross-region | VPN Gateway ($280/month for 2) | Global connectivity config (included) |
| Security enforcement | NSGs (can be overridden locally) | Security Admin Rules (cannot be overridden) |
| New VNet onboarding | Create peerings + NSGs manually | Tag it → auto-joins group → inherits topology + security |
| Scale | O(N²) management overhead | O(1) configuration management |

### Closing Statement

> "Azure Virtual Network Manager transforms network management from an N-squared problem into a centralized, policy-driven operation. You define topology once, group your VNets logically, and AVNM handles the underlying infrastructure. Security admin rules give you unbreakable guardrails that even local administrators can't override. And it works across regions without VPN gateways."

---

## Troubleshooting

| Issue | Resolution |
|---|---|
| Connectivity test fails | Check AVNM deployment status — configurations must be deployed, not just created |
| Security rule not blocking | Verify security admin config is deployed to the correct region |
| VM unreachable via Bastion | Confirm Bastion subnet exists in hub VNet and AVNM hub-spoke config is deployed |
| Cross-region ping fails | Verify `isGlobal: True` on the connectivity configuration |

## Cleanup

```bash
azd down --purge --force
```
