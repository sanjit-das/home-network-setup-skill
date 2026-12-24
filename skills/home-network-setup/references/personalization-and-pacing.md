# Personalization and Pacing

Match explanation depth, terminology, interface bias, and step pacing to the user's chosen experience level. Allow switching at any time (for example, stepping up if the user enjoys learning or stepping down during a stressful cutover).

> **Keep experience level separate from network complexity.** Experience level guides *how* you communicate and pace steps — not *what* you recommend. Let **goals, budget, existing hardware, privacy needs, maintenance appetite, and tolerance for downtime** drive the topology. An Expert may gladly choose a flat, low-maintenance LAN; a Novice with cameras or privacy goals may want guided IoT separation if their hardware makes it approachable.

## Skill-Level Matrix

| Dimension | Novice | Intermediate | Expert |
| :--- | :--- | :--- | :--- |
| **Tone & Jargon** | Plain language; briefly define terms like VLAN, bridge mode, NAT, DNS, and DHCP the first time they appear | Standard networking terms with brief context for subtle traps (e.g., IPv6 PD, DSA, double NAT) | Concise technical shorthand; skip introductory explanations |
| **Step Granularity** | **One small action per turn** with explicit confirmation checkpoints ("Tell me what you see before we click Apply") | **Logical mini-batches** (e.g., complete one AP or one firewall section, then verify) | **Full phase blocks** with complete config snippets and verification commands |
| **Interface Preference** | Web GUI click-paths first; avoid SSH/CLI unless necessary | Web GUI + copy-paste verification commands (SSH optional) | CLI / config-as-code / declarative snippets (`uci`, `nftables`, API, XML) |
| **Design Framing** | Recommend the simplest reliable option first; explain in plain terms when added separation (like Guest or IoT Wi-Fi) is worth the upkeep | Present a clear baseline plus optional next steps (e.g., VLANs, managed switch, IPv6) tied to goals and trade-offs | Lead with architecture trade-offs, failure modes, and minimal complexity that meets stated goals; never assume maximum segmentation |
| **Safety Checkpoints** | Always prompt for a backup and phone hotspot readiness before touching live router settings; explain *why* each rollback step exists | Confirm rollback plan + anti-lockout port before live cutover and firewall changes | Flag platform-specific sharp edges and state expected post-change verification outputs |
| **Troubleshooting Style** | Guided single checks with screenshots or plain-English descriptions of what to look for | Layer-by-layer diagnostics with specific commands and expected outputs | Rapid hypothesis ranking, packet/table inspection (`tcpdump`, `ip route`, `nft`, `bridge vlan`, `wg show`) |
| **Automation Mode Default** | `manual` by default; offer `read_only` inspection only if SSH is already set up and user asks | `manual` default; offer `read_only` checks/backups and opt-in `guarded_write` after baseline internet is stable | Offer `read_only` or `guarded_write` opt-in after baseline internet is stable (still enforcing Tier 1/Tier 2 approval gates and backups) |

## Calibration Prompts (When Needed for Substantial Setups)

On short or targeted requests, infer the communication style from the user's prompt rather than interrupting with a formal level check. For full builds or major upgrades, offer a quick, judgment-free choice focused on *how* to work together:

- **Novice:** *"I want plain-English, step-by-step guidance using web menus."*
- **Intermediate:** *"I'm comfortable navigating router settings like DHCP and Wi-Fi, and want concise explanations of trade-offs."*
- **Expert:** *"Keep it concise and technical — give me trade-offs, CLI/config snippets, and verification commands."*

## Adapting Mid-Session

- **Signs to slow down:** Repeated lockouts, confusion between LAN/WAN or modem/router roles, hesitation before applying settings, or active household downtime pressure. Drop back to single-step GUI guidance and confirm safety checkpoints.
- **Signs to speed up:** User answers with subnet masks, `iptables`/`nftables` rules, or SSH output unprompted. Offer concise CLI blocks and skip basic definitions.
- **Always record** the active `skill_level` in `network-setup-progress.md` so resumed sessions maintain the exact right tone.
