# Firewall, IPv6, Remote Access & Hardening

Security principles and reference rules for the primary router/firewall. Treat the tables below as **reference starting points** — tailor zones, exceptions, and trade-offs to the user's actual hardware, ISP, and compatibility needs.

## Core Principle: Dual-Stack Parity (Where IPv6 Is Enabled)

Whenever IPv6 is enabled on a zone, apply its firewall rules identically across IPv4 and IPv6 (`family any`, or explicitly mirrored rule pairs on platforms that split families). Never leave IPv6 defaulting to wider access than IPv4.

## Reference Zone-to-Zone Forwarding Matrix

| Source Zone | Destination Zone | Example Policy | Notes |
| :--- | :--- | :--- | :--- |
| `trusted` | `wan` | **Allow** | Standard internet access |
| `trusted` | `iot` | **Allow (new connections)** *(or specific ports only)* | Trusted hosts may initiate connections to IoT devices (broadly for phone apps/casting, or restricted to specific management/hub/cast ports); IoT may send reply packets back via stateful tracking (`ESTABLISHED,RELATED`). |
| `trusted` | `mgmt` *(optional)* | **Admin hosts only** | Restrict switch/AP/router/BMC management to explicit admin IPs |
| `iot` | `trusted`, `mgmt`, `guest` | **Reject / Drop (new connections)** | Default deny new lateral connections toward PCs, NAS, hypervisors, and BMCs (stateful `ESTABLISHED,RELATED` replies to `trusted`-initiated sessions still return). |
| `iot` | `wan` | **Allow** | Optionally restrict/redirect DNS (`53`) and NTP (`123`) to the router; weigh compatibility before blocking DoT (`853/tcp`) |
| `iot` | `router` (`input`) | **Reject** (exceptions below) | Allow only DHCPv4/v6, DNS, NTP, and required ICMPv6 |
| `guest` | `wan` | **Allow** | Internet-only; enable AP client isolation |
| `guest` | `trusted`, `iot`, `mgmt`, `router` | **Reject / Drop** | Allow only DHCPv4/v6, DNS, and required ICMPv6 to `router` |
| `vpn` | `trusted` / `wan` | **Peer-scoped Allow** | Limit by peer `allowed_ips`; never allow anonymous/unpaired access |
| `wan` | `router` (`input`) | **Drop / Reject** | Allow only explicit VPN UDP port (if using direct WireGuard) + DHCP/essential ICMPv6. **Never expose admin UI or SSH** |
| `wan` | all internal zones | **Drop / Reject** | No unsolicited inbound connections |

> **Initiating `trusted → iot` trade-off:** Allowing all new connections from `trusted` to `iot` is simpler and avoids breaking consumer phone apps, AirPrint, or local hubs. Restricting `trusted → iot` to specific ports/hosts reduces exposure if a trusted PC is compromised, at the cost of extra rule maintenance. Choose based on the user's threat model and maintenance appetite — and keep `iot` unable to *initiate* new connections into `trusted` either way.

## Router Input Exceptions (IoT & Guest)

| Protocol / Port | Family | Purpose |
| :--- | :--- | :--- |
| `udp/67` | IPv4 | DHCPv4 lease acquisition/renewal |
| `udp/547` | IPv6 | DHCPv6 requests |
| `tcp,udp/53` | Any | Local DNS resolver on primary router |
| `udp/123` | Any | Local NTP time sync (IoT if needed; optional on Guest) |
| `icmpv6` (`RS`, `NS`, `NA`, `packet-too-big`, `time-exceeded`) | IPv6 | Essential neighbor discovery, SLAAC, and path MTU discovery |

## DNS, NTP & UPnP Policy (Goals & Trade-Offs)

- **Centralized DNS & NTP:** Running DHCP, DNS, and NTP on the primary router (and disabling rogue DHCP/DNS servers on APs) simplifies troubleshooting and keeps logs, TLS checks, and VPN handshakes synchronized.
- **IoT DNS/NTP Handling:**
  - *Security goal:* prevent IoT devices from bypassing local DNS filtering/logging or drifting out of time sync.
  - *Options & trade-offs:* **Passive** (advertise router DNS/NTP via DHCP/RDNSS — lowest breakage), **Redirect** (IPv4 DNAT `tcp,udp/53` and `udp/123` to the router — catches hardcoded plain DNS), or **Strict block** (also reject outbound `iot -> wan` `tcp,udp/53`, `udp/123`, and `853/tcp` DoT on IPv4/IPv6 — strongest enforcement, though some smart devices with hardcoded DNS/DoH may fail or spam retries). Pick the level that matches the user's devices and appetite for troubleshooting.
- **UPnP:**
  - *Security goal:* prevent untrusted or compromised devices from silently opening unsolicited inbound ports.
  - **IoT and Guest:** Keep UPnP **disabled**.
  - **Trusted LAN:** Default **off** is safest. If gaming consoles, P2P, or VoIP apps genuinely need automatic port mapping, explain the risk and offer alternatives: manual port forwards (where predictable) or ACL-scoped UPnP restricted to specific trusted host IPs if the router supports it.

## IPv6 Design & Audit Checklist

Enabling IPv6 across every VLAN is a **deliberate design choice**, not an automatic requirement. The security goal is avoiding unintended IPv6 firewall bypasses or half-working dual-stack setups:

- **Prefix Delegation (PD):** Check whether the ISP delegates a prefix larger than `/64` (typically `/56` or `/60`; request explicitly in DHCPv6-PD client settings). If the ISP only gives a single `/64`, you can only serve one routed VLAN with GUA IPv6 — explain the trade-off and let the user choose between single-VLAN IPv6 or deliberately disabling IPv6.
- **GUA vs. ULA:** Public GUA prefixes come from ISP PD for internet access. A local ULA `/48` provides stable internal IPv6 addresses even when ISP prefixes rotate (optional — skip if not needed).
- **SLAAC & DHCPv6:** For each IPv6-enabled VLAN, verify router advertisements (`RA`), RDNSS DNS announcements, and distinct `/64` prefix hints.
- **Outbound & Inbound Parity:** Confirm `iot -> wan` IPv6 works, `iot -> trusted` IPv6 is **rejected**, and unsolicited `wan -> internal` IPv6 is **dropped** (or if the hardware's IPv6 firewalling is limited, consider disabling IPv6 and documenting why).
- **Router Service Exposure:** Confirm web UI and SSH are unreachable on the router's WAN IPv6 GUA and IoT/Guest IPv6 addresses.

## Remote Access Patterns

Choose the simplest model that covers the user's real needs:

- **Overlay / Mesh VPN (e.g., Tailscale, ZeroTier, NetBird):** Easiest zero-inbound-port remote access; works behind ISP CGNAT; ideal for phones, laptops, and servers. Restrict subnet-router routes and ACLs instead of granting blanket LAN access.
- **Self-Hosted WireGuard + DDNS:** Ideal when connecting a **travel router** or site-to-site client back home, or as an independent backup VPN. Requires a public IPv4 (or IPv6), a single forwarded/opened UDP port, strong pre-shared keys, and automated DDNS updates.
- **Both:** Acceptable when each has a distinct documented role (e.g., overlay VPN for devices + WireGuard for travel router). Never expose router web UI, SSH, SMB, hypervisors, or BMCs directly to the public internet.

## Service & Management-Host Access Matrix

Document explicit boundaries for sensitive LAN services:
- **Router / Switch / AP Admin UIs & SSH:** Trusted/Management VLAN only; HTTPS-only on web UIs; disable remote WAN management; disable SSH password auth once keys are configured.
- **File Sharing (SMB/NFS) & Personal Cloud Apps:** Trusted VLAN + authorized VPN peers only; blocked from IoT/Guest/WAN.
- **Hypervisor UI & SSH:** Trusted/Admin hosts + authorized admin VPN only.
- **Server BMC / IPMI:** **Dedicated admin workstation(s) / Management VLAN only**; zero IoT/Guest/WAN access.

## Firmware, Wireless & Logging Hardening

- **Unique Credentials:** Distinct, strong passwords for every router, switch, AP, vendor cloud account (enable MFA), and Wi-Fi SSID.
- **Rotate Default/Vendor Cloud Passwords:** Especially for cloud-managed consumer mesh accounts.
- **Wireless Encryption:**
  - Prefer **WPA3-Personal (SAE)** (or WPA2/WPA3 transition for compatibility) on modern APs.
  - Fall back to **WPA2-AES (CCMP)** on legacy APs or IoT devices that lack WPA3 support.
  - **Never** use WEP, WPA1, or TKIP.
- **Logging:** Enable adequate local ring-buffer logging; review periodically for blocked lateral traffic, DHCP issues, VPN handshakes, and DDNS errors. Optionally ship syslog to a local server/VM.
- **Firmware Maintenance:** Track exact release versions and installed packages alongside config backups; schedule quarterly update checks.
