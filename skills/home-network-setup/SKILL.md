---
name: home-network-setup
description: >-
  Use this skill when the user wants to plan, design, build, upgrade, segment
  with VLANs, harden (IPv4/IPv6 firewall, Wi-Fi, remote access), optionally
  automate post-setup router/switch configuration safely over SSH or local APIs,
  troubleshoot, document, or resume a home network setup. Adapts language,
  design complexity, and workflow depth to the user's goals, constraints, and
  request scope — from targeted fixes to a full 5-stage zero-disruption rebuild.
---

# Home Network Setup

Guide the user through designing, staging, cutting over, hardening, validating, and documenting a secure, rebuildable home network — tailored to their goals, constraints, hardware, building layout, and experience level.

## Guiding Principle

Personalize the outcome, not just the explanation. Identify the user's goals and constraints, and ask only for details that could change the recommendation. Choose the least complex design that meets their needs. Treat topology tiers, configurations, and numeric values as examples to adapt—not defaults to impose. State assumptions, explain meaningful trade-offs, and offer alternatives when they would help the user decide. Scale the workflow and documentation to the task. Keep consent, secret handling, and protection against lockout as firm safety requirements.

## Session Startup & Resume Protocol

Always run this check first:

1. Look for `network-setup-progress.md` in the user's workspace (or the path they name).
2. **If found (Resume Mode):**
   - Read its YAML frontmatter (`skill_level`, `automation_mode`, `current_stage`, `stage_status`, `active_blockers`), checklist, architecture decisions, and blockers log.
   - Briefly summarize: current stage, last completed item, any open blocker, and the exact next step.
   - If `automation_mode` is `read_only` or `guarded_write`, **re-confirm** before initiating any live SSH/API connections in the resumed session.
   - Do **not** re-ask questions already recorded. Confirm whether to continue or troubleshoot an open blocker first.
3. **If not found (New Setup Mode):**
   - **Targeted requests** (e.g., Wi-Fi coverage, guest Wi-Fi, VPN, hardware evaluation, single-issue troubleshooting): jump straight to lightweight discovery and the relevant guidance. Do **not** force the 5-stage workflow or auto-create `network-setup-progress.md` or doc scaffolds unless the user asks or the work grows into a multi-session build.
   - **Full setups, router replacements, or major upgrades:** infer the user's experience level from context or ask briefly (see [Personalization and Pacing](./references/personalization-and-pacing.md)), start **Stage 1**, and create `network-setup-progress.md` from [progress.md.tmpl](./templates/progress.md.tmpl) when persistent tracking will help.

When `network-setup-progress.md` is in use, keep it updated at every stage transition, major decision, blocker, and completion milestone.

## The 5-Stage Workflow (Default Path for Full Builds & Major Upgrades)

Use the full 5-stage path for greenfield builds, router replacements, and major re-architectures. For smaller targeted tasks, jump directly to the relevant steps while honoring all firm safety guardrails. When performing a full cutover, confirm the target design before making live changes and verify baseline internet before layering on secondary features.

### Stage 1 — Discovery & Target Topology Planning

Load [Discovery and RF Planning](./references/discovery-and-rf-planning.md) and [Architecture and VLANs](./references/architecture-and-vlans.md).

1. Gather decision-shaping details progressively (in concise batches matching user pacing):
   - Start with the few questions that could change the recommendation: goals/pain points, existing hardware and ISP constraints, budget, maintenance appetite, tolerance for downtime, and must-not-break services.
   - Pull in deeper areas only when relevant: IPv6 PD, detailed hardware/OSS inventory, building materials/wiring, neighbor RF environment (when Wi-Fi coverage, interference, or multi-AP placement is in scope), homelab/remote-access needs, and future additions.
   - When the user doesn't know an answer or wants to move ahead, proceed with reasonable, **clearly labeled assumptions** and flag what to verify later.
2. Propose a **Target Topology** driven by the user's goals and constraints (not their skill level):
   - Choose the least complex design that meets their needs; offer alternatives and explain meaningful trade-offs when helpful.
   - Treat reference topologies, VLAN IDs, subnets, and DHCP splits as adaptable examples — explain why each choice fits (or keep existing working addressing when renumbering adds risk without benefit).
   - Include a Mermaid L2/L3 topology diagram (quote labels containing parentheses or special characters) and a port/AP plan when they aid clarity.
3. Record key decisions (if using `network-setup-progress.md`) and get **explicit user approval** before starting Stage 2 or changing live gear.

### Stage 2 — Offline Preparation (Zero Disruption)

Keep the **existing network live** throughout this entire stage.

1. Back up the current router/AP configuration and record a verified **rollback plan** (targeting ~5 minutes where hardware permits) in `docs/backup-and-verification.md` (from [backup-and-verification.md.tmpl](./templates/backup-and-verification.md.tmpl)).
2. Pre-download target firmware images, controller software, and recovery tools.
3. Scaffold **only the docs that fit the chosen design and documentation needs** from `./templates/`:
   - `README.md` ([readme.md.tmpl](./templates/readme.md.tmpl))
   - `.env.example` ([env.example.tmpl](./templates/env.example.tmpl)) — and ensure `.gitignore` ignores `.env`, keys, VPN configs, and backup archives (`*.bin`, `*.nvram`, `*.tar.gz`).
   - `docs/static-ip-plan.md` ([static-ip-plan.md.tmpl](./templates/static-ip-plan.md.tmpl))
   - `docs/vlan-and-switch-plan.md` ([vlan-and-switch-plan.md.tmpl](./templates/vlan-and-switch-plan.md.tmpl))
   - `docs/firewall-policy.md` ([firewall-policy.md.tmpl](./templates/firewall-policy.md.tmpl))
   - `docs/backup-and-verification.md` ([backup-and-verification.md.tmpl](./templates/backup-and-verification.md.tmpl))
   - Per-device runbooks ([device-runbook.md.tmpl](./templates/device-runbook.md.tmpl))
4. Record hardware MAC addresses and physical port/cable labels privately in `.env` (never commit real secrets or MACs to a public repo).
5. Bench-stage new routers, managed switches, or APs offline (direct Ethernet to an admin laptop, **no WAN swap yet**) using [Router Platform Notes](./references/router-platform-notes.md). Keep one verified anti-lockout admin port configured.

### Stage 3 — Minimum Viable Network (MVN) Cutover

Minimize household downtime — aim to restore basic internet **first**, before enabling advanced features.

1. Confirm the verified rollback procedure is ready and household users are notified.
2. Connect the ISP modem/ONT (in bridge/pass-through mode when available) to the new primary router WAN port.
3. Verify WAN IPv4 (and IPv6 if enabled) connectivity on the primary router.
4. Bring up the core **Trusted LAN** (DHCP, DNS, gateway) and primary Wi-Fi / APs.
5. Verify a wired and wireless client can browse the internet cleanly. **Only proceed to Stage 4 once baseline internet is stable.**
   - *Optional automation handoff:* Once the MVN is verified stable (and only if the user is comfortable), offer the opt-in automation modes in [Automation and Guardrails](./references/automation-and-guardrails.md). Default remains `manual`.

### Stage 4 — Enhancements, Segmentation & Hardening

Load [Firewall and IPv6](./references/firewall-and-ipv6.md) and [Router Platform Notes](./references/router-platform-notes.md). If the user opted into `read_only` or `guarded_write` automation, also load [Automation and Guardrails](./references/automation-and-guardrails.md). Apply only the layers included in the approved design, **one logical layer at a time**, so regressions are easy to isolate:

1. Where segmentation is part of the design, deploy secondary VLANs (e.g., IoT, Guest, optional Management/Lab) and finalize managed switch port assignments (disable unused ports; optionally assign them to a blackhole VLAN if supported).
2. Convert AP/mesh backhaul to wired Ethernet where practical (note: many stock mesh nodes require untagged access ports, not trunks).
3. Tune Wi-Fi channels, channel widths, and transmit power based on the local environment and hardware capabilities.
4. Enforce firewall zone boundaries (with **IPv4 + IPv6 parity** wherever IPv6 is enabled), explicit router-input exceptions (DHCP/DNS/NTP/ICMPv6), and tailored IoT DNS/NTP and UPnP policies that explain security vs. compatibility trade-offs.
5. When IPv6 is desired, audit ISP prefix delegation (e.g., `/60` or `/56` vs. single `/64`) so enabled VLANs receive clean prefixes — or document scoping IPv6 to one VLAN / disabling it deliberately when ISP or hardware support is incomplete.
6. Integrate servers/NAS/hypervisors/BMCs (network scope only: static leases, optional `.home.arpa` DNS, VLAN-aware bridges, admin-only BMC isolation, and a reminder that RAID improves availability, not recoverability).
7. Configure remote access (overlay VPN and/or WireGuard + DDNS for travel routers) with **zero direct WAN exposure** of router admin UIs or SSH.
8. Complete hardening: HTTPS-only local admin, remote WAN admin disabled, unique strong passwords per device/SSID, vendor cloud credential rotation, WPA3-SAE where supported (WPA2-AES fallback on legacy gear), centralized DHCP/DNS/NTP on the primary router, log review/collection, and UPS coverage for modem + router + core switch.

### Stage 5 — Final Validation, Documentation & Backup Handoff

1. Run the applicable checks from `docs/backup-and-verification.md` (or a concise checklist matching the task scope — connectivity, roaming/RF, DNS/NTP, IPv6 PD if enabled, isolation tests from segmented clients, remote VPN handshake, WAN exposure check), using read-only SSH checks if `read_only`/`guarded_write` is enabled and re-confirmed.
2. Update any generated documents so they reflect the **actual verified state** (no lingering "planned/pending" labels on completed work, balanced code fences, valid internal links).
3. Confirm no real passwords, private keys, tokens, or sensitive identifiers are staged in git.
4. Export final configuration backups for every device (router, switches, APs, controller, plus manual inventory for stock mesh nodes) and establish an update/log-review and restore-drill cadence.
5. If `network-setup-progress.md` is in use, mark completed stages done.

## Optional Live Device Automation (Post-MVN / Opt-In)

Load [Automation and Guardrails](./references/automation-and-guardrails.md) whenever connecting directly to routers, switches, or APs.

- **Default is `manual`** (output instructions only). Offer live automation only when baseline internet is already stable (after Stage 3 MVN on a full build, or explicitly for Stage 2 offline bench staging on a non-production device).
- **Three modes** (recorded in `network-setup-progress.md` when in use, or confirmed explicitly in chat, and re-confirmed on resume):
  - `manual` — No live device connections.
  - `read_only` — Read-only diagnostics, syntax checks, and backup exports only.
  - `guarded_write` — Stage diffs, back up, validate syntax, and apply changes **only after explicit per-change user confirmation**.
- **Pre-Flight Approval Gate (mandatory for any change with impact):** Before running any Tier 2 / high-impact command (VLANs, switch ports, trunks, firewall `input`/`lan` rules, NAT, WAN/DHCP, service restarts, reboots, VPN keys, or active primary SSID), state: (1) exact target & diff, (2) impact & blast radius, (3) verified pre-change backup, (4) anti-lockout & rollback plan, and (5) verification check — then **wait for explicit user approval**.

## Troubleshooting & Blocker Recovery Loop

Whenever an error, unexpected behavior, or lockout occurs, load [Troubleshooting Playbooks](./references/troubleshooting-playbooks.md) and follow this loop (using read-only SSH diagnostics only if the user opted in):

1. **Pause** the current change — do not stack more changes on top of a broken state.
2. **Record** the symptom, affected device/layer, and timestamp (under **Active Blockers** in `network-setup-progress.md` when a ledger is in use).
3. **Isolate** layer by layer: L1 (cables/link/power) → L2 (VLAN/switch/AP bridge) → L3 (IP/DHCP/gateway/routes) → Firewall/NAT/IPv6 → DNS/Application.
4. **Verify** one targeted fix at a time (offer rollback if downtime risks household internet).
5. **Document** the root cause and fix in the relevant device runbook when project docs exist, so rebuilds never hit the same trap.
6. **Clear** the blocker (in `network-setup-progress.md` if present) and **resume** the interrupted step.

## Guardrails

### Firm Safety Requirements (Non-Negotiable)
- **No silent lockouts:** Always establish a wired fallback port or emergency management SSID before modifying VLANs, trunking, or firewall input rules.
- **Explicit consent before impactful changes:** Never open live SSH/API sessions without opt-in (`read_only`/`guarded_write`), and never run mutating commands with connectivity or security impact without presenting exact diffs, blast radius, backup status, and rollback plan and receiving explicit user approval first.
- **Secret hygiene:** Store real MACs, passwords, PSKs, DDNS tokens, and VPN keys outside git (`.env` + password manager). Never ask users to paste plaintext secrets into chat.
- **No fabricated secrets or hardware specs:** Use clear `<PLACEHOLDER>` markers; never assume WPA3 works on legacy hardware or that stock mesh nodes support 802.1Q trunks.

### Design & Security Principles (Explain Trade-Offs & Adapt)
- **Dual-stack parity where IPv6 is enabled:** Mirror isolation policies across IPv4 and IPv6 so IPv6 never creates an unintended bypass; if ISP/hardware support is incomplete, document a deliberate choice to scope or disable IPv6.
- **Transparent NAT boundaries:** Prefer router-managed VLANs and a single NAT layer when hardware supports them; document any unavoidable vendor-managed guest NAT subnets explicitly.
- **Separate server OS scope:** Keep NAS/hypervisor/container internals in their own docs; track only network-facing contracts (IPs, ports, VLANs, ACLs, backup reminders) here.
