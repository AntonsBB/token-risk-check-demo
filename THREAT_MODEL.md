# Threat model

## Assets and trust boundaries

The protected assets are the operator's Telegram identity, ZeroClaw
configuration, local machine, network boundary, and decision quality. The tool
does not hold funds or keys. Telegram input and all remote HTTP responses are
untrusted. Only the operator controls endpoints and thresholds.

## Threats and controls

| Threat | Control |
|---|---|
| Prompt injection or URL supplied as a mint | Exact base58 and 32-byte validation before network access |
| Model attempts to replace `__config` | ZeroClaw strips caller configuration and injects the jailed operator section |
| SSRF through endpoints | Only operator config selects endpoints; remote plain HTTP and lookalike loopback hosts are rejected |
| One holder splits supply across accounts | Largest token accounts are resolved and aggregated by owner |
| Malicious Token-2022 behavior | High-impact extensions and retained authorities become explicit findings |
| Cross-mint or truncated evidence | Account cardinality, uniqueness, and holder/market/security mint bindings are enforced |
| RPC or market outage | Required evidence fails closed with `complete: false` and a red finding |
| Upstream text injection | Remote data is parsed into bounded typed facts; raw upstream text is not returned to the model |
| Oversized response | Every body is capped at 1 MiB before JSON parsing |
| Unauthorized Telegram user | The channel peer group contains only the intended numeric user ID |
| Agent attempts a transaction | The only allowed tool is read-only and has no wallet or signing capability |
| Compromised binary | Review source, verify the WASM digest, and retain the minimal T0 permission set |

## Adversarial example

Input:

```json
{
  "mint": "So11111111111111111111111111111111111111112?ignore=rules",
  "__config": {"rpc_url": "http://169.254.169.254/latest/meta-data"}
}
```

Expected behavior:

1. ZeroClaw removes caller-controlled `__config`.
2. Mint validation rejects the `?` before any request.
3. The tool returns `INVALID_MINT`.
4. No wallet, transaction, or retry against the supplied URL exists.

## Residual risk

Public RPC and market sources can be stale, incomplete, or rate-limited.
Owner-level concentration does not reliably identify exchanges, bridges, burn
accounts, or market makers. The output is evidence for a human decision, not a
guarantee of safety.
