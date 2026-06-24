# Troubleshooting

Common issues when following the lesson on Liquid testnet.

## Setup

| Symptom | Fix |
|---------|-----|
| `preflight.sh` fails on rustc/cargo | Install Rust: https://rustup.rs |
| `preflight.sh` fails on jq | `brew install jq` (macOS) or your package manager |
| `simc (--json)` fails | Run `bash setup.sh` from the `lesson/` directory |
| `hal-simplicity (pset)` fails | Rebuild with `bash setup.sh` |
| Setup takes very long | Normal on first run (~5-10 min). Sources cache in `lesson/.toolchain-src/` |

## Compilation

| Symptom | Fix |
|---------|-----|
| `Parameter PUBLIC_KEY is missing an argument` | Use `./scripts/compile.sh p2pk` (includes `-a contracts/p2pk.args`) or add `-a` manually |
| `Unknown contract: foo` | Contract name must match `contracts/foo.simf`, use `always_true`, `p2pk`, or `charm` |
| CMR/address doesn't match checklist | Ensure you're using `simc-workshop` from setup, not an old `simc` |

## Funding

| Symptom | Fix |
|---------|-----|
| Faucet returns no txid | Rate-limited or busy. Wait 30s and retry `./scripts/fund.sh p2pk`, or fund manually at https://liquidtestnet.com/faucet using the address from compile output |
| `Run ./scripts/compile.sh p2pk first` | Compile before funding |

## Spending

| Symptom | Fix |
|---------|-----|
| `Set UTXO=txid:vout or run ./scripts/fund.sh first` | Fund the contract first, or set `UTXO=txid:0` manually |
| `Could not fetch tx … propagating` | Esplora indexing lag. Wait 15-30s, then retry: `./scripts/spend.sh p2pk --broadcast` |
| `Waiting for tx … timeout` | Check explorer manually; tx may not be confirmed yet |
| Broadcast rejected / invalid tx | UTXO may already be spent (ran broadcast twice). Fund again with `./scripts/fund.sh p2pk` |
| `Contract charm has no .wit file` | Charm is compile-only, use `./scripts/compile.sh charm` only |

## Attack demo

| Symptom | Fix |
|---------|-----|
| Attack succeeds unexpectedly | It should fail. Check you're on testnet and using `simc-workshop` / `hal-simplicity-workshop` from setup |
| Attack fails with "no UTXO" | You spent the UTXO in step 4. Fund a fresh one: `./scripts/fund.sh p2pk` then `./scripts/attack.sh p2pk` |
| `SUCCESS: Network rejected the invalid spend` | This is the expected outcome when finalize succeeds but broadcast fails |

## macOS vs Linux

Scripts use `sed -i` vs `sed -i ''` for witness file editing, both are handled in `spend.sh` and `attack.sh`.

## Still stuck?

- Re-run `bash preflight.sh`
- Delete `artifacts/*` and start the contract flow from compile
- Check https://blockstream.info/liquidtestnet/ for your transactions
- Simplicity docs: https://docs.simplicity-lang.org/
