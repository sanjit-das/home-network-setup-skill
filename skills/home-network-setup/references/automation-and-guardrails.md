# Automation and Guardrails

Rules for optional, user-consented **live device automation** (such as SSH or local API access to routers, managed switches, APs, and network checks on servers) once the initial Minimum Viable Network (MVN) is stable.

## 1. Eligibility & Opt-In Modes

Live automation is **strictly opt-in** and defaults to **`manual`**.

- Offer automation only when baseline internet is already stable (**after Stage 3 MVN** on a full build, or explicitly during **Stage 2 offline bench staging** on a non-production device connected directly to the admin workstation).
- Record the user's chosen mode and authorized hosts in `network-setup-progress.md` when a progress ledger is in use (otherwise confirm them explicitly in chat).

| Mode | What the Agent May Do |
| :--- | :--- |
| **`manual`** *(default)* | Output instructions, diffs, and verification commands only. **Never** open SSH or API connections to live devices. |
| **`read_only`** | Connect over SSH / local API to authorized hosts strictly for read-only inspection, diagnostics, syntax checks, and exporting backups. **Zero configuration mutations.** |
| **`guarded_write`** | Inspect, stage uncommitted diffs, validate syntax, export pre-change backups, and apply configuration changes **only after explicit user confirmation per change**. |

### Session Re-Confirmation Rule
When resuming from `network-setup-progress.md` and `automation_mode` is `read_only` or `guarded_write`, **re-confirm** before initiating live connections in the new session (*"You previously enabled `guarded_write` on `<host>`. Proceed with read-only checks first?"*). Never assume stale consent authorizes immediate mutations.

---

## 2. Transport & Credential Hygiene

- Prefer **SSH key-based authentication** using `~/.ssh/config` host aliases and `ssh-agent`, or narrowly scoped local API tokens stored in `.env`.
- **Never** ask the user to paste plaintext passwords, private keys, or API secrets into chat.
- **Redact secrets from output:** Never print private keys, pre-shared keys, Wi-Fi passphrases, password hashes, or tokens when inspecting device configs (filter out fields such as `key`, `private_key`, `preshared_key`, `password`, `secret`, and `token`).
- Verify host aliases and target IPs explicitly before connecting; never scan the network blindly for open SSH ports.
- If the execution environment lacks direct LAN/SSH reachability (for example a restricted sandbox), fall back cleanly to `manual` copy-paste commands rather than attempting workarounds.

---

## 3. Three-Tier Impact Classification

Classify every command **before** running it:

| Tier | Description & Examples | Approval Required |
| :--- | :--- | :--- |
| **Tier 0 — Read-Only & Backups** | Diagnostics, status checks, dry-run validation, and off-device backup exports (e.g., `ip -br addr`, `bridge vlan show`, `fw4 check`, `ifstatus`, `wg show` handshakes without keys, `logread`, `sysupgrade -b`). | Allowed within `read_only` / `guarded_write` after session confirmation on authorized hosts. |
| **Tier 1 — Low-Impact / Easily Reversible** | Changes unlikely to interrupt existing traffic or admin access (e.g., adding a new static DHCP lease or `.home.arpa` DNS record, adjusting a secondary/unused SSID channel, adding a narrow logging rule on a secondary VLAN). | Show exact command/diff + expected effect and get **explicit user approval** before running. Verify afterward. |
| **Tier 2 — High-Impact / Lockout- or Outage-Risk** | Any edit to VLANs, `bridge-vlan`, trunks, PVID, or switch ports; firewall `input` or `lan`/`mgmt` rules; NAT/masquerade; WAN/WAN6, routing, or DHCP server enable/disable; network, firewall, or SSH service restarts; device reboots; active VPN endpoint/key updates; primary SSID credentials. | **Mandatory 5-Point Pre-Flight Approval Gate** below — every single time. |

---

## 4. Mandatory 5-Point Pre-Flight Approval Gate (Tier 2)

Before executing **any** Tier 2 action, present all five items and wait for explicit user approval (e.g., *"yes"* / *"proceed"*):

1. **Exact Target & Change:** Host alias/IP and the exact commands or staged config diff (`uci changes`, unified diff, etc.).
2. **Impact & Blast Radius:** Which VLANs, SSIDs, users, servers, or SSH sessions may drop, and the expected downtime window (seconds vs. minutes).
3. **Pre-Change Backup:** Confirm a fresh off-device backup was exported and saved outside git *before* making the change.
4. **Anti-Lockout & Rollback Plan:** Confirm an active fallback access path (dedicated wired port or emergency SSID) and the exact rollback command or timed auto-revert timer.
5. **Immediate Verification Check:** The exact post-change command or test proving the change succeeded before committing permanently.

---

## 5. Platform-Safe Automation & Auto-Rollback Patterns

- **OpenWrt (SSH):**
  - Export `sysupgrade -b` off-router first.
  - Stage edits with `uci set` / `uci add` (uncommitted), review `uci changes` (redacting any secrets), and run `fw4 check` before touching the firewall.
  - For risky network or firewall changes, snapshot `/etc/config/network` and `/etc/config/firewall` to `/tmp/prechange/` and arm a timed revert guard (e.g., restore + reload after 90 seconds unless canceled after verified reachability) so a severed SSH session recovers automatically.
  - Note: run `uci commit` only after staging is approved, and confirm connectivity before canceling any rollback timer.
- **DD-WRT (SSH):**
  - Export an NVRAM backup first.
  - Test `iptables` changes in **RAM only** first before writing them into `rc_firewall` / NVRAM, so a simple power-cycle recovers cleanly from a lockout.
- **Managed Switches (SSH CLI):**
  - Apply edits to **running-config only**.
  - Use a timed reload safety net (`reload in <minutes>`) where supported.
  - Save to startup-config (`write memory` / `copy run start`) **only after** verifying trunk/access reachability.
- **OPNsense / pfSense:**
  - Prefer **read-only** SSH diagnostics (`ifconfig`, `pfctl -sr`, `netstat -rn`) and use the official REST API or Web GUI for mutations rather than hand-editing `config.xml` over SSH.
- **Servers / NAS / Hypervisors:**
  - Limit automation to network-facing checks (`ip -br addr`, `bridge vlan`, `ss -tulpn`, DNS/NTP/connectivity tests); keep OS, storage, and application configuration in separate workflows.

---

## 6. Hard Prohibitions & Dropped-Session Protocol

- **Never** run mutating commands without explicit user approval in the immediately preceding turn (and never bundle multiple unrelated Tier 2 changes into one unverified command).
- **Never** run destructive reset/wipe commands (`firstboot`, `mtd erase`, factory reset, recursive deletes on system paths).
- **Never** bypass a failed syntax check (`fw4 check` errors, invalid switch syntax) by forcing a reload.
- **If SSH disconnects unexpectedly after a change:**
  1. **Stop immediately** — do not keep firing blind reconnect-and-mutate retries.
  2. Wait for the timed auto-rollback timer (if armed) to revert the device.
  3. Re-test reachability and switch straight to [Troubleshooting Playbooks](./troubleshooting-playbooks.md) (**Playbook 1: Locked Out of Router or Switch Admin UI**).
  4. Log the incident in `network-setup-progress.md` and note what to tighten before retrying.
