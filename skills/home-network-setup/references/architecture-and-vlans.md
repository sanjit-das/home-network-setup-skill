# Architecture and VLANs

Example topologies, addressing conventions, switching patterns, wired backhaul rules, and server/homelab network contracts. Pick the **least complex** architecture that satisfies the user's goals, budget, hardware, privacy needs, maintenance appetite, and downtime tolerance.

> **Examples, not mandates:** The patterns, VLAN IDs, subnets, DHCP pools, and switch conventions below are illustrative starting points. Explain *why* a choice fits the user's constraints, adapt numbers to their equipment and existing layout, and consider keeping existing working addressing when renumbering adds risk without real benefit.

## Example Topology Patterns (Adapt to Goals & Constraints)

### Pattern A — Simple & Low-Maintenance
- Best when reliability, budget, and minimal upkeep matter most — regardless of experience level.
- Single router (ISP gateway in bridge mode + consumer router/mesh) + optional built-in Guest Wi-Fi.
- Flat Trusted LAN for household devices + isolated Guest SSID.
- Focus on strong passwords, firmware updates, wired backhaul if mesh is used, and clean backups.

### Pattern B — Segmented Home Network (Example Multi-VLAN Layout)
- Best when the user wants stronger isolation for IoT devices, cameras, or guests and owns (or wants) VLAN-capable gear (e.g., OpenWrt, OPNsense/pfSense, UniFi/Omada gateway + managed switch).
- Example VLANs (renumber freely to fit existing gear or preferences):
  - **VLAN 10 — Trusted / Main** (`192.168.10.0/24`): Workstations, phones, printers, NAS, AP management.
  - **VLAN 20 — IoT / Isolated** (`192.168.20.0/24`): Smart home devices, cameras, appliances, legacy 2.4 GHz gear.
  - **VLAN 30 — Guest** (`192.168.30.0/24` or dedicated guest subnet): Visitors, internet-only.
  - **VLAN 999 — Blackhole / Unused** *(optional)*: No L3 interface; assigned to administratively disabled unused switch ports where supported.
- Optional transitional step: reuse an older AP as an untagged IoT AP or an isolated AP-mode Guest VAP until upgrading to a multi-SSID VLAN-capable AP.

### Pattern C — Advanced Homelab & Defense-in-Depth (Example)
- Best when running self-hosted/exposed services, hypervisors, or out-of-band server management and willing to maintain extra rules.
- Builds on Pattern B with optional additions such as:
  - **VLAN 40 / 50 — Lab / DMZ** (example IDs) for self-hosted/exposed services or untrusted test VMs.
  - **VLAN 99 — Management** (example ID) for router/switch/AP management UIs and **out-of-band server BMCs/IPMI** (reachable only from designated admin workstation(s) or admin VPN).
  - **VLAN-aware hypervisor bridges** (trunked switch ports feeding VMs/LXCs on specific VLANs).
  - Dual-homed / bonded uplinks, centralized syslog/metrics, and automated off-site backup networks.

## Addressing & Naming Guidelines (Examples to Adapt)

- **Subnet naming clarity (optional):** Aligning the third octet with the VLAN ID (`VLAN 10 → 192.168.10.0/24`, `VLAN 20 → 192.168.20.0/24`) can make logs and firewall rules easier to scan.
- **VPN-collision subnets:** Avoiding `192.168.0.0/24`, `192.168.1.0/24`, and `10.0.0.0/24` matters mainly if you use WireGuard/VPN from hotels, coffee shops, or corporate networks. If remote VPN isn't planned, keeping a working default subnet can be a reasonable low-risk trade-off.
- **Example Infrastructure vs. Client Split:** Adapt to router defaults and household size; one clear convention is:
  - `.1` = Gateway / Router
  - `.2`–`.99` = Static infrastructure (switches, APs, servers, NAS, BMC, printers)
  - `.100`–`.249` = Dynamic DHCP client pool
- **Local Domain:** When internal hostnames are useful, `.home.arpa` (RFC 8375) is recommended (`router.home.arpa`, `nas.home.arpa`, `pve.home.arpa`); avoid `.local` (reserved for mDNS) and unregistered public domains. Simpler networks can skip custom local DNS.
- **Static IP vs. DHCP Reservation:** Bind DHCP static leases by active interface MAC address (store real MACs outside public git). If an AP uses a manually hardcoded LAN IP instead of DHCP, add a matching static DNS host record on the primary router.
- **Stock Mesh Nodes:** In Bridge Mode, many consumer mesh systems funnel admin access through the **parent node**. Assigning a static lease to the parent node and letting child nodes pull dynamic DHCP is valid — record child node MACs and room locations for troubleshooting.

## Managed Switch & Port Design

Always replace ad-hoc assumptions ("the AP is plugged into port 4") with a **named VLAN/port matrix** documenting:
`Port | Connected Device | Mode (Access/Trunk/Hybrid) | PVID | Untagged VLAN | Tagged VLANs | Admin State | Notes`

Key rules:
- **Trunk ports:** Carry tagged VLANs between router ↔ switch, switch ↔ switch, and switch ↔ VLAN-capable APs/hypervisors.
- **Access ports:** Untag a single VLAN (and set matching PVID) for workstations, printers, single-VLAN servers, IoT hubs, and non-VLAN-aware APs/mesh nodes.
- **Unused ports:** Administratively **disable** them; as an optional defense-in-depth step on switches that support it, also assign them to an empty blackhole VLAN (e.g., `999`) with no Layer 3 gateway.
- **Anti-lockout order:** Configure trunk uplinks and Trusted VLAN membership **before** removing default VLAN 1 access, keeping a dedicated Trusted access port connected while applying changes.
- **Port headroom heuristic:** When buying a switch, leaving roughly **10–25% spare ports** helps avoid immediately running out if you add servers, BMCs, or wired mesh nodes later.

## Wired vs. Wireless Mesh Backhaul

- Prefer **Ethernet backhaul** (or MoCA 2.5 over existing coax) for as many mesh/AP nodes as practical — improves latency, roaming consistency, and resilience dramatically.
- **Stock mesh caveat:** Consumer mesh nodes in Bridge Mode generally do **not** accept 802.1Q VLAN trunks. Wire every node to an **untagged Trusted VLAN access port**.
- **Managed switch caveat:** Aggressive STP/loop-prevention, IGMP snooping, or Energy-Efficient Ethernet (EEE) on budget managed switches can cause consumer mesh nodes to silently drop Ethernet backhaul and fall back to wireless. Verify backhaul status in the mesh UI after connecting.
- Use wireless backhaul only for nodes where cabling is genuinely impractical.

## Avoiding Unnecessary Double NAT

Extra NAT layers break local printing, casting, SMB discovery, IPv6 reachability, and make troubleshooting opaque:
- Put the ISP modem/ONT in **Bridge Mode** whenever supported.
- Put downstream routers/mesh nodes in **AP / Bridge Mode** so only **one** primary router performs NAT, DHCP, DNS, and firewalling.
- **Exception (Vendor Guest NAT / AP-mode Guest VAP):** Document any unavoidable secondary NAT subnet (such as a stock mesh Guest Network or temporary AP-mode guest SSID) explicitly in the IP plan, note that the primary router cannot see individual clients behind it, and verify isolation empirically.

## Server, NAS & Homelab Network Contracts

Keep OS/application installation docs **separate** from the home-network docs. Capture only the **network-facing contract** per server:
- Assigned VLAN, static IP, `.home.arpa` hostname, gateway/DNS.
- Exposed service ports and protocols (e.g., SMB `445/tcp`, web apps, SSH `22/tcp`, hypervisor UI, overlay VPN UDP).
- Allowed vs. blocked source zones (no IoT/Guest access to SMB, hypervisor UIs, or BMCs).
- Hypervisor bridge readiness (e.g., enable VLAN-aware bridging if multi-VLAN VMs are planned).
- **BMC / IPMI / Out-of-Band Management:** Check whether it uses a dedicated or shared NIC port; restrict strictly to **admin workstation(s) / Management VLAN** — older server BMCs frequently run legacy TLS/IPMI firmware.
- **Availability ≠ Recoverability:** Explicitly remind users that **RAID (e.g., RAID 5/1)** protects uptime against disk failure, **not** accidental deletion, ransomware, surges, or theft. Verify separate off-server / 3-2-1 backups before expanding homelab services.

## Aging Hardware Lifecycle Note

When reusing older consumer routers/APs as secondary APs (especially Wi-Fi 4 / early Wi-Fi 5 hardware without vendor updates or WPA3-SAE), keep them behind a strict VLAN firewall (e.g., IoT-only) and record a roadmap item to eventually consolidate them into a modern 802.1Q VLAN-capable AP supporting WPA3 and multiple SSIDs over one trunk port.
