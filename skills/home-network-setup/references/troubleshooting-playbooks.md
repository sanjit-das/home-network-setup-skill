# Troubleshooting Playbooks

Follow the **6-Step Blocker Recovery Loop** whenever an error, lockout, or unexpected behavior occurs, then jump to the matching playbook below.

## The 6-Step Blocker Recovery Loop

1. **Pause:** Stop the current stage step immediately. Never stack new changes on top of a broken state.
2. **Log:** Record the symptom, affected device/VLAN, exact error message, and timestamp (under **Active Blockers** in `network-setup-progress.md` when a progress ledger is in use).
3. **Isolate by Layer:** Test bottom-up:
   - **L1 (Physical):** Power, link LEDs, cable seated, correct port.
   - **L2 (Switching/Wi-Fi):** VLAN tag/untag/PVID, AP bridge mode, SSID-to-VLAN mapping, backhaul link.
   - **L3 (IP/Routing):** Client IP/mask/gateway, DHCP server source, routing table, double NAT.
   - **L4 (Firewall/NAT/IPv6):** Rule order, masquerade/NAT, IPv6 vs. IPv4 asymmetry, missing return state.
   - **L5 (DNS/NTP/App):** Resolver reachability, DoT/DoH bypass, clock drift (breaks TLS & WireGuard).
4. **Minimal Fix:** Apply **one** targeted fix (if household internet is down past the agreed window, execute your rollback plan first and debug offline).
5. **Verify & Document:** Confirm the fix works, and when project runbooks exist, record root cause + exact fix so rebuilds never hit it again.
6. **Resume:** Mark the blocker resolved (in `network-setup-progress.md` if present) and return to the interrupted step.

---

## Playbook 1: Locked Out of Router or Switch Admin UI

- **Check:** Did a VLAN, PVID, or firewall `input` change drop your access? Verify the admin laptop's IP, subnet, and Ethernet port.
- **Try:** Move to your pre-designated fallback access port or emergency AP SSID; try the gateway IP directly (not DNS); try SSH if web UI is blocked.
- **Recover:** If using OpenWrt, reboot into failsafe mode (press reset during boot when LED blinks rapidly) or revert recent UCI edits. On managed switches/APs without serial console, revert via saved config backup after factory reset.
- **Prevent:** Never remove default VLAN access until the new trunk/management path is tested from a second session.

## Playbook 2: No Internet After WAN Cutover / Modem Bridge Mode

- **Check:** Cable plugged into **WAN** port (not LAN); ISP modem fully rebooted *after* switching to bridge mode (many cable modems lock onto the previous device's MAC address until power-cycled for 1–2 minutes).
- **Inspect:** Does the router WAN interface have a public IPv4 (or ISP CGNAT) and default route? Test `ping 1.1.1.1` from the router itself before testing LAN clients.
- **Next:** If router pings IP but not domains → DNS issue. If router has internet but clients don't → LAN gateway/NAT masquerade/firewall forwarding issue.

## Playbook 3: DHCP Conflicts / Wrong Subnet Assigned

- **Symptom:** Clients intermittently get wrong gateway, wrong subnet, or lose connectivity.
- **Cause:** A secondary router or AP still has its built-in DHCP server enabled (rogue DHCP).
- **Fix:** Verify `ipconfig /all` or DHCP lease info to identify the rogue DHCP server IP, disable DHCP on every downstream AP/bridge, and renew client leases. On multi-interface APs (e.g., DD-WRT guest VAP), add `no-dhcp-interface=br0` explicitly.

## Playbook 4: AP-Mode Guest Wi-Fi Gets IP but No Internet / No DNS

- **Symptom:** Guest client connects and gets an IP on the guest subnet, but pages fail to load.
- **Common Causes (especially DD-WRT):**
  1. Built-in **Net Isolation** left **enabled** in AP mode (blocks `br0` completely, including the upstream gateway). Disable Net Isolation and use `iptables` subnet drops instead.
  2. Missing `POSTROUTING MASQUERADE` rule out `br0` (upstream router has no return route to the guest subnet).
  3. `iptables` rule order error (`-I` inserts at the top — a broad `DROP` placed *after* an `ACCEPT` runs *first*).
  4. DHCP hands out the AP's own IP as DNS while `INPUT` blocks port `53`. Push public DNS via `dhcp-option` (preferred) or allow `tcp,udp/53` on the guest interface.

## Playbook 5: Wired Mesh Node Silently Falls Back to Wireless Backhaul

- **Check:** Inspect node status in the mesh app/UI (`Ethernet` vs. `Wireless`).
- **Isolate:** Swap patch cable/port; confirm Gigabit link light; bypass intermediate wall jacks to test direct to switch.
- **Managed switch traps:** Disable **loop-prevention**, **Energy-Efficient Ethernet (EEE)**, and test toggling **IGMP snooping** on mesh ports. Verify the node is on an **untagged Trusted VLAN access port** (not a trunk).

## Playbook 6: IPv6 Works on Main LAN but Missing on IoT / Guest VLAN

- **Check:** Inspect DHCPv6-PD lease on WAN interface (`ifstatus wan6` on OpenWrt or gateway status page).
- **Root cause:** Many ISPs hand out only a single `/64` unless a larger prefix (`/60` or `/56`) is explicitly requested.
- **Fix:** Request `/60` (or `/56`) on WAN6, assign `ip6assign '64'` with unique `ip6hint` values per VLAN, restart `wan6`, and re-check client SLAAC/RDNSS. If the ISP genuinely refuses more than a single `/64`, document the limitation and deliberately disable IPv6 on secondary VLANs rather than leaving partial/broken state.

## Playbook 7: IoT Device Fails to Pair or Cast Across VLANs

- **Pairing:** Temporarily connect the setup phone to the IoT SSID (or 2.4 GHz radio) during onboarding — many IoT apps expect L2 proximity during initial Wi-Fi provisioning.
- **Compatibility:** Disable WPA3/PMF temporarily or put the device on a **2.4 GHz WPA2-AES** SSID (many smart plugs/appliances fail on 5 GHz, WPA3-only, or combined SSIDs).
- **Casting/Discovery:** If cross-VLAN casting/printing is genuinely required, document the exact narrow exception (mDNS reflector or targeted port rule from `trusted → iot` only — never open `iot → trusted` broadly).

## Playbook 8: Slow Wi-Fi or Random Drops (RF / Neighbor Interference)

- **Check:** Confirm client band (`2.4` vs. `5`/`6 GHz`), link rate, signal (`dBm`), and channel overlap with neighbors.
- **Fix (test against your hardware & local environment):**
  - Try setting 2.4 GHz to **20 MHz** on non-overlapping channels (commonly **1, 6, or 11** per your local regulatory domain; pick least busy per AP).
  - Try narrowing 5 GHz from `80/160 MHz` to **`40 MHz`** in crowded areas; move off DFS channels if radar events trigger drops.
  - On multi-AP setups, try lowering AP transmit power slightly to reduce sticky-client roaming issues (`2.4 GHz` lower than `5 GHz`, where hardware supports tuning).
  - Keep Zigbee/Thread hubs off channels overlapping your busy 2.4 GHz Wi-Fi channel.

## Playbook 9: VPN / WireGuard Handshake Fails

- **Check in order:**
  1. **System clock:** Check NTP sync on *both* router and client (large drift breaks WireGuard/TLS).
  2. **DDNS resolution:** Confirm external DNS resolves your hostname to the current WAN IP (compare against router WAN status).
  3. **CGNAT / Double NAT:** Verify the router's WAN IP matches the public IP seen externally; if CGNAT, switch to an overlay VPN (or relay).
  4. **Firewall / Port:** Confirm the exact UDP port is open on `wan → router` input (and not blocked by hotel/corporate outbound Wi-Fi).
  5. **Keys & AllowedIPs:** Confirm matching public/private/pre-shared keys and non-overlapping `allowed_ips`.
