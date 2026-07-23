# Discord showcase draft

## ZeroClaw Solana Risk Gate — a read-only mint screen in Telegram

**Who it is for**

Operators, researchers, moderators, and treasury teams that want a fast
first-pass risk gate in the chat channel they already use.

**What it does**

A user sends a Solana mint to a real Telegram bot. A locally hosted ZeroClaw
agent selects the `token-risk-check` WASM tool, reads public Solana RPC,
DexScreener, and GoPlus evidence, and returns a deterministic red/amber/green
report with explicit uncertainty. Missing required evidence fails closed.

**ZeroClaw features used**

- real Telegram channel with one authorized peer;
- local Ollama model;
- model-selected WIT/WASM tool execution;
- jailed plugin configuration;
- supervised risk profile and minimal tool allow-list;
- persistent local session state.

**Custody and threat model**

T0, read-only. The plugin has only `http_client` and `config_read`. It has no
wallet, key, signer, transaction builder, simulation, or submission path.
Prompt injection, SSRF, cross-mint evidence, owner-splitting, malformed
responses, oversized bodies, and high-impact Token-2022 extensions are covered
by deterministic validation and tests.

**Verified result**

The real channel path completed end to end on 22 July 2026: Telegram delivered
the canonical USDC mint, ZeroClaw selected the tool, the WASM plugin returned
live evidence, and the second-turn answer appeared in Telegram. The current
release has 18 passing host tests.

**Links**

- Use-case and reproduction package:
  https://github.com/AntonsBB/token-risk-check-demo
- Plugin source:
  https://github.com/AntonsBB/zeroclaw-plugins/tree/codex/token-risk-check/plugins/token-risk-check
- Threat model:
  https://github.com/AntonsBB/token-risk-check-demo/blob/main/THREAT_MODEL.md
- Archived technical-review context:
  https://github.com/zeroclaw-labs/zeroclaw-plugins/pull/93
- Video: `<ADD FINAL CONTINUOUS VIDEO URL>`

**Limitations**

This is a deterministic screen, not a contract audit or a price prediction.
Public data changes between runs. Concentrated-liquidity control remains
explicitly unverified when the available fields cannot prove it.
