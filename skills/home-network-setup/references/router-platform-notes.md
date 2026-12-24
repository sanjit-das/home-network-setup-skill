# Router & AP Platform Notes

Platform-specific configuration details, common traps, and backup methods across major home-network ecosystems. Load only the section matching the user's hardware.

## OpenWrt

- **Switch architecture:** Modern OpenWrt targets use **DSA (`bridge-vlan`)** under `/etc/config/network`, not legacy `swconfig`. Attach VLANs to `br-lan.<id>` with `list ports 'port:t'` (tagged) or `'port:u*'` (untagged + PVID).
- **Firewall (`fw4` / `nftables`):** Default `fw4` supports dual-stack rules via `option family 'any'`. Always run `fw4 check` before reloading.
- **IPv6 PD (when enabling IPv6 across multiple VLANs):** On `wan6`, explicitly set `option reqprefix '60'` (or `'56'` if the ISP supports it), and give each IPv6-enabled VLAN `option ip6assign '64'` plus distinct `option ip6hint` values so every subnet receives its own `/64`.
- **Onboard Wi-Fi:** If dedicated APs cover the home and the router's onboard wireless chipset has unstable or unmaintained drivers, disable the onboard radios cleanly (`option disabled '1'`).
- **NTP Server:** Set `option enable_server '1'` under `config timeserver 'ntp'` in `/etc/config/system` to serve consistent time across VLANs.
- **Backups:** `sysupgrade -b /tmp/backup-router-$(date +%F).tar.gz` (plus record release version and installed extra packages such as WireGuard or DDNS scripts).
- **Anti-lockout:** Keep one dedicated Trusted access port configured and test `fw4` rules carefully before editing `lan` zone `input`.

## OPNsense / pfSense

- **VLANs:** Create VLAN interfaces bound to the physical LAN parent NIC, assign them as interfaces, enable static IPv4 + IPv6 (`Track Interface` from WAN with unique prefix IDs), and add DHCP/RA services per VLAN.
- **Firewall evaluation:** Rules evaluate **top-down, first-match** (and Floating rules run before Interface rules). Place explicit `Block/Reject` rules for RFC1918/private aliases *below* explicit router-service `Pass` rules (DHCP, DNS, NTP) and *above* the general `Pass to any` internet rule.
- **Aliasing:** Create a `PRIVATE_NETS` alias (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, plus ULA `fc00::/7`) to keep IoT/Guest block rules clean and readable.
- **DNS & DHCP:** Use Unbound DNS (enable local `.home.arpa` host overrides) and configure DHCP per interface (ensure rogue AP DHCP is off).
- **Backups:** Export full XML config backups (excluding or encrypting sensitive keys) after every change.

## DD-WRT

- **AP Mode basics:** On **Setup → Basic Setup**, assign a static LAN IP inside the subnet (matching gateway & DNS on the primary router), set **DHCP Type = Disable**, and record a matching DNS host entry on the primary router.
- **AP-Mode + Unbridged Guest Virtual AP (VAP) Gotcha:**
  - When adding an unbridged guest VAP (e.g., `wlX.Y`) on a DD-WRT AP whose uplink is `br0` (WAN disabled), **disable** the built-in **Net Isolation** toggle — in AP mode, `Net Isolation` blocks all traffic to `br0`, which also kills internet access because the upstream gateway is reached through `br0`.
  - Keep **AP Isolation = Enable** (blocks guest-to-guest traffic), **Multicast forwarding = Disable**, **Network Configuration = Unbridged**, and assign a dedicated subnet (e.g., `192.168.40.1/24`).
  - Use **Setup → Networking → Multiple DHCP Server** on the guest interface only (keeping Basic Setup DHCP disabled). Remember DD-WRT's lease time field is in **minutes** (`1440` = 24 hours).
  - Push public DNS to guests directly (e.g., in **Services → Services → DNSMasq → Additional DNSMasq Options**: `no-dhcp-interface=br0` and `dhcp-option=<vap>,6,1.1.1.1,9.9.9.9`) so guests never query internal DNS or need router-input port `53`.
  - In **Administration → Commands → Save Firewall**, add `iptables` rules (note `-I` inserts at the top, so order matters):
    1. `POSTROUTING` `MASQUERADE` from the guest subnet out `br0`.
    2. `INPUT` `DROP` on the guest interface, with `udp --dport 67` `ACCEPT` placed *above* it.
    3. `FORWARD` allow `br0 -> <vap>` `ESTABLISHED,RELATED` and `<vap> -> br0`, with `DROP` rules to `192.168.0.0/16`, `10.0.0.0/8`, `172.16.0.0/12`, and `100.64.0.0/10` placed *above* them.
- **Security & Encryption:** Enable **HTTPS** local Web GUI, disable **Remote Management**, use unique admin vs. Wi-Fi passwords. Many older DD-WRT builds on legacy chipsets lack reliable WPA3-SAE — use **WPA2-AES (CCMP)** (never TKIP/WEP).
- **Backups:** Export NVRAM backup archives (**Administration → Backup**) and note the exact DD-WRT build number.

## Controller-Managed Systems (e.g., UniFi, Omada)

- **Native VLAN SSIDs:** Define VLAN-only or routed networks in the controller, map each SSID directly to its VLAN ID (Trusted, IoT, Guest), and feed APs via **trunk ports** (management VLAN untagged, client VLANs tagged).
- **Isolation:** Enable **Client Isolation / L2 Isolation** on Guest and optionally IoT SSIDs, *and* still define explicit gateway firewall rules (do not rely on Wi-Fi-level isolation alone).
- **Backups:** Export controller site backups (settings-only for compact rebuilds) and record controller version + device adoption credentials outside git.
- **Switches & STP:** Configure RSTP/STP priorities intentionally and keep unused switch ports disabled (and mapped to a blackhole/quarantine VLAN where supported and desired).

## Stock Consumer Routers & Mesh Systems

- **Single Router Role:** When pairing with a dedicated primary router/firewall, place the consumer router or mesh system into **Bridge / AP Mode** to avoid double NAT.
- **Parent vs. Child Addressing:** Many mesh systems route all management through the parent node; assign a static DHCP lease to the parent node and allow child nodes to pull dynamic DHCP leases (recording each child's MAC and room location for troubleshooting).
- **Trunk Limitations:** Stock mesh hardware typically does **not** accept 802.1Q VLAN trunks — always wire nodes to **untagged Trusted VLAN access ports**.
- **Vendor Guest Network Limitations:** Built-in Guest Mode on a bridged mesh often creates a hidden **vendor-managed NAT** behind the parent IP. Your primary router cannot apply per-client firewall rules or DNS logging to those guest clients. Treat it as a convenience layer and test isolation empirically.
- **Wired Backhaul Check:** Always verify in the vendor app/UI that Ethernet-connected child nodes report **wired/Ethernet backhaul** (and disable switch EEE/loop-prevention if a node falls back to wireless).
- **Backups:** Because stock mesh systems rarely offer full config export, maintain a manual ledger of MACs, serial numbers, firmware versions, room locations, and wireless settings (stored securely outside public git).
