# Home Network Setup Skill

A cross-agent AI skill that guides everyone, from **Novice** to **Expert**, through planning, staging, cutting over, hardening, troubleshooting, and documenting a secure, rebuildable home network.

## What It Covers

### 5-Stage Guided Workflow (Default Path for Full Builds & Major Upgrades)
The workflow scales to the task: focused requests (such as Wi-Fi tuning, guest Wi-Fi, VPN setup, or troubleshooting) jump straight to the relevant guidance, while full builds and major upgrades follow this zero-disruption sequence:

1. **Discovery & Target Topology Planning:** Starts with decision-shaping questions (goals, constraints, budget, maintenance appetite, downtime tolerance), pulls in deeper ISP/hardware/wiring/RF details only as needed, and proposes the least complex topology that fits while labeling assumptions and explaining trade-offs.
2. **Offline Preparation (Zero Disruption):** Backs up the existing live network, writes a verified rollback plan (targeting ~5 minutes where hardware permits), scaffolds only the docs and secret templates that fit the design, downloads firmware, and bench-stages replacement hardware while the current internet stays live.
3. **Minimum Viable Network (MVN) Cutover:** Swaps WAN and core Trusted LAN/Wi-Fi in the shortest safe downtime window so household internet is restored first.
4. **Enhancements, Segmentation & Hardening:** Adds the layers included in the approved design: optional IoT/Guest/Management VLANs, wired backhaul, environment-matched RF tuning, firewall rules (with IPv4/IPv6 parity where IPv6 is enabled), tailored DNS/NTP/UPnP trade-offs, remote access, credential/WPA hardening, server network contracts, and UPS coverage.
5. **Final Validation, Documentation & Backup Handoff:** Runs applicable connectivity, roaming, isolation, DNS/NTP, and WAN-exposure tests, finalizes any generated docs with zero committed secrets, exports backups, and sets a maintenance/restore-drill cadence.

### Built-In Capabilities
- **Personalized Outcome & Pacing:** Uses experience level (**Novice**, **Intermediate**, **Expert**) to tailor language, GUI vs. CLI bias, and pacing, while letting goals, budget, hardware, privacy needs, maintenance appetite, and downtime tolerance drive topology complexity.
- **Persistent Progress & Seamless Resume:** Optionally maintains `network-setup-progress.md` (human-readable Markdown with lightweight YAML frontmatter) for multi-session builds so any new chat session picks up at the exact step and open blocker.
- **Structured Troubleshooting Loop:** Pauses on any error or lockout, runs layer-by-layer diagnostics, records the resolution in your runbooks, and resumes the interrupted step.
- **Guarded Live Automation (Opt-In, Post-MVN):** Once baseline internet is live, users comfortable with SSH or local API access can opt into `read_only` inspections and backups or `guarded_write` configuration with 3-tier impact classification, mandatory pre-flight approval prompts (diff, blast radius, backup, rollback), and anti-lockout auto-revert patterns.
- **Rebuildable Documentation Generation:** Generates a clean, git-ready documentation set from generic templates (`README.md` with Mermaid topology, IP plan, VLAN/switch matrix, firewall policy, device runbooks, backup/verification checklist, `.env.example`).

## Supported Router & AP Ecosystems
- **OpenWrt** (DSA `bridge-vlan`, `fw4`, IPv6 PD)
- **OPNsense / pfSense**
- **DD-WRT** (including AP-mode guest-isolation gotchas)
- **Controller-Managed APs/Gateways** (e.g., UniFi, Omada)
- **Stock Consumer Routers & Mesh Systems** (bridge/AP mode, vendor guest NAT caveats, wired backhaul)

## Installation

### Universal CLI (`skills.sh`)
```sh
npx skills add sanjit-das/home-network-setup-skill
```

### Google Antigravity
- **Plugin:** Place this repository in `~/.gemini/config/plugins/home-network-setup/` (uses `plugin.json`).
- **Workspace Skill:** Copy or symlink `skills/home-network-setup` into `.agents/skills/home-network-setup` (or `.agent/skills/home-network-setup`).

### Claude Code
- **Plugin Marketplace:**
  ```text
  /plugin marketplace add sanjit-das/home-network-setup-skill
  /plugin install home-network-setup@sanjit-das-skills
  ```
- **Standalone Skill:** Copy or symlink `skills/home-network-setup` into `.claude/skills/home-network-setup` (or `~/.claude/skills/home-network-setup`).

### OpenAI Codex
- Copy or symlink `skills/home-network-setup` into `.agents/skills/home-network-setup` (or `~/.agents/skills/home-network-setup`). Includes `agents/openai.yaml` metadata.

### Cursor, GitHub Copilot & Gemini CLI
- **Cursor:** Plugin manifest at `.cursor-plugin/plugin.json` (local test via `~/.cursor/plugins/local`), or standalone skill in `.agents/skills/` / `.cursor/skills/`.
- **GitHub Copilot:** `.agents/skills/` or `.github/skills/`
- **Gemini CLI:** `.agents/skills/` or `~/.gemini/skills/`

### Local Installer Script
Clone this repo and run:
```sh
chmod +x install.sh
./install.sh --agent all --scope project --dir /path/to/your-network-docs
# Or install globally for a specific agent:
./install.sh --agent claude --scope global
./install.sh --agent codex --scope global --copy
```

## Example Starter Prompts
- *"Plan a secure home network upgrade tailored to my home, devices, and skill level."*
- *"Resume my home network setup from `network-setup-progress.md`."*
- *"My guest Wi-Fi devices get an IP address but no internet; help me troubleshoot and update my docs."*

## Repository Layout

```text
home-network-setup-skill/
├── LICENSE
├── README.md
├── plugin.json                         # Antigravity plugin manifest
├── assets/
│   └── logo.svg                        # Square plugin icon (128x128)
├── .claude-plugin/
│   ├── plugin.json                     # Claude Code plugin manifest
│   └── marketplace.json                # Claude Code marketplace manifest
├── .cursor-plugin/
│   └── plugin.json                     # Cursor Marketplace plugin manifest
├── install.sh                          # Cross-agent local installer
└── skills/
    └── home-network-setup/
        ├── SKILL.md                    # Canonical Agent Skills entry point
        ├── agents/
        │   └── openai.yaml             # OpenAI Codex manifest
        ├── references/                 # Progressive-disclosure domain guides
        └── templates/                  # Rebuildable doc & progress templates
```

## License

MIT License, © 2026 [sanjit-das](https://github.com/sanjit-das)
