# Discovery and RF Planning

Treat this file as a **conditional menu of discovery topics**, not an all-at-once questionnaire. Ask only the questions that could change your recommendation, follow up progressively as the picture clarifies, and use **clearly labeled assumptions** whenever the user doesn't know an answer or wants to keep moving.

## Start Small (Decision-Shaping Questions First)

Begin with the handful of details most likely to steer the design:

1. **Goal or pain point:** What are you trying to accomplish or fix (e.g., better coverage, guest Wi-Fi, isolating smart devices, remote access, full rebuild)?
2. **Existing gear & constraints:** What router/ISP setup do you have today, and what is your budget for new hardware?
3. **Maintenance appetite & downtime tolerance:** Do you want "set it and forget it," or are you happy maintaining VLANs/custom firmware and short cutover windows?
4. **Must-not-break services:** Are there work-from-home needs, hubs, static IPs, or family-critical devices that must stay online?

Pull from the sections below **only when the answer could change the recommendation** — never dump the entire checklist on the user.

## 1. Current State & Pain Points

- What devices currently provide internet, routing, switching, and Wi-Fi?
- Which parts work well today (keep if practical) and what fails (dead zones, buffering, double NAT, dropping smart devices, no remote access, aging firmware)?
- Are there any existing static IPs, port forwards, VPNs, smart-home hubs, or family-critical services that must not break?
- Is there an existing documentation folder or backup archive?

## 2. ISP, WAN & IPv6

- Connection type: Fiber (ONT), Cable (modem/gateway), DSL, Fixed Wireless / 5G, or Satellite.
- Advertised download / upload speeds (determines whether CPU/NAT/SQM or multi-gig ports matter).
- Does the ISP gateway support true **bridge / IP pass-through mode**? Can its built-in Wi-Fi and public hotspot radios be disabled?
- IP addressing: Public IPv4, static IPv4, or **CGNAT** (CGNAT prevents inbound WireGuard/port-forwarding without an overlay VPN or VPS relay).
- IPv6 support: Available? Does the ISP delegate a `/56`, `/60`, or only a single `/64` prefix via DHCPv6-PD?

## 3. Available Hardware & OSS Inventory

Inventory everything the user **already owns** before suggesting purchases:

- **Routers / Firewalls:** Vendor consumer routers, ISP gateways, business gateways, x86 mini-PCs (multi-NIC), or SBCs. Note model, approximate age, port speeds, and whether it supports **open-source firmware** (OpenWrt, OPNsense, pfSense, DD-WRT) or stays on stock firmware.
- **Switches:** Port count, speed (1G / 2.5G / 10G), **managed (802.1Q VLAN)** vs. unmanaged, PoE / PoE+ budget.
- **Wireless APs / Mesh Nodes:** Count, Wi-Fi generation (Wi-Fi 4/5/6/6E/7), vendor vs. controller-managed, bridge/AP mode support, VLAN SSID support, Ethernet port availability for wired backhaul.
- **Power Protection:** Existing UPS units (which gear is covered — modem, router, core switch, servers?).
- **Upgrade Budget:** Zero-cost (reuse only), modest (e.g., small managed switch / cables), or open to replacing core router/APs.

## 4. Users, Devices & Traffic Profiles

- **Household users:** Total people, work-from-home video calls, remote learners, frequent guests.
- **Trusted devices:** Laptops, desktops, phones, tablets, printers (note if wireless casting/AirPrint across subnets matters).
- **IoT / Smart Home:** Approximate count, hubs (Zigbee/Z-Wave/Thread/Matter), cameras/doorbells, smart TVs/streaming sticks, voice assistants, appliances (many legacy devices require **2.4 GHz WPA2-AES only**).
- **Servers / Homelab / NAS:** File sharing, media/photo hosting, hypervisors, VMs/containers, out-of-band BMC/IPMI management modules.
- **Remote & Travel Access:** Phones/laptops accessing home files remotely, site-to-site or **travel router** VPN tunnels back home.

## 5. Building Geometry, Materials & Wiring

- Home type and approximate size (sq ft or sq m) and number of floors/basements/outbuildings/garages/attics.
- **Wall/floor attenuation heuristics (verify in place — real materials and layouts vary widely):**
  - *Low (drywall, wood frame):* 5 GHz often travels ~2–3 rooms; 6 GHz ~1–2 rooms.
  - *Medium (plaster over wood lath, tile, glass):* Plan tighter AP spacing; 5 GHz drops more steeply.
  - *High (brick, cinderblock, reinforced concrete, stone, foil-backed insulation, metal ductwork, radiant floor heating):* Expect closer to 1 AP per floor/zone connected by wire rather than relying on wireless mesh hops.
- **Existing cabling:** Ethernet drops (Cat5e/Cat6/Cat6a), patch panel location, **coax outlets** (MoCA 2.5 adapter option), or powerline as a last resort. Where is the ISP entry point relative to the ideal central AP location?

## 6. Neighbor & RF Interference Assessment *(Conditional)*

Use this section only when **Wi-Fi coverage, performance, interference, or multi-AP placement** is in scope. When helpful, ask the user to scan nearby Wi-Fi networks (using a phone/laptop Wi-Fi analyzer app or router survey tool) at **2–3 representative spots** in the home. Treat the channel, width, and power values below as **starting heuristics** to adapt to the user's region, hardware controls, and measured environment:

- **Density:** Detached rural/suburban house, townhouse/rowhouse, or dense apartment/condo?
- **2.4 GHz band (crowded, longest range):**
  - Typically use **20 MHz on non-overlapping channels** — commonly **1, 6, or 11** in North America (respect the local regulatory domain where channels 1–13 apply, and avoid 40 MHz in almost all environments).
  - Pick the least congested channel per AP; alternate channels across neighboring APs.
  - Avoid auto-channel thrashing if a steady low-noise channel performs better; otherwise modern auto-channel tools can be acceptable.
- **5 GHz band (primary client band):**
  - Common starting points: **40 MHz** in crowded apartments (better stability, less overlap), **80 MHz** in low/moderate-density homes (higher peak throughput), and **160 MHz** only in low-interference environments or dedicated wireless backhaul.
  - Note **DFS channels** (exact ranges vary by country, e.g., 52–144): offer cleaner spectrum but can pause/switch if radar (airports, weather, military) is detected nearby.
- **6 GHz band (Wi-Fi 6E/7, shortest range):**
  - Ideal for high-speed same-room clients; verify legacy device fallback on 5 GHz / 2.4 GHz.
- **Transmit Power & Roaming (multi-AP heuristic):**
  - On multi-AP setups, overly loud APs can cause "sticky clients" that refuse to roam and asymmetric phone-to-AP reachability. Single-AP homes rarely benefit from lowering power.
  - Where your hardware allows power tuning (some consumer devices only expose Low/Medium/High or Auto), a common starting point is setting 2.4 GHz lower than 5 GHz (for example, Low–Medium vs. Medium–High, roughly `~6–12 dBm` apart) and aiming for adjacent-AP overlap around `-65` to `-70 dBm` — then adjusting based on real client roaming.
- **Non-Wi-Fi interference sources:** Microwaves, baby monitors, cordless phones, Bluetooth/Zigbee hubs (pick a Zigbee channel such as 15, 20, or 25 that sits away from your chosen busy 2.4 GHz Wi-Fi channel when possible), USB 3.0 hubs/enclosures near 2.4 GHz radios, large mirrors/aquariums/appliances.

## 7. Future Enhancements Roadmap

Capture planned additions *now* so VLAN IDs, IP ranges, and switch ports leave room without redesigning later:

- Managed 802.1Q switch (or larger PoE+ switch)
- Wired Ethernet backhaul for mesh/APs (or new Ethernet/MoCA runs)
- Consolidating aging APs into a single multi-SSID VLAN-capable AP
- Dedicated Management/BMC VLAN or Homelab/DMZ VLAN
- Whole-network DNS filtering / ad-blocking / local recursive DNS
- Remote VPN (overlay VPN and/or WireGuard + DDNS)
- UPS coverage for modem + router + switch (not just servers)
- Automated off-server backups (3-2-1 rule) and centralized syslog/monitoring
