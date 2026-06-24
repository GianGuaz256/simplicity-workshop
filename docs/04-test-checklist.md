# Test Checklist

Use this after completing the lesson to verify everything worked.

## Environment

- [ ] `bash preflight.sh` exits with `All good!`
- [ ] `simc-workshop --help` shows `--json` flag
- [ ] `hal-simplicity-workshop simplicity pset --help` works

## Contract 1: Always true

- [ ] `./scripts/compile.sh always_true` succeeds
- [ ] Program is `JA==`
- [ ] CMR starts with `c40a1026`
- [ ] `artifacts/always_true.info.json` exists
- [ ] `hal-simplicity-workshop simplicity info "JA=="` shows `type_arrow: "1 → 1"`

## Contract 2: P2PK

- [ ] `./scripts/compile.sh p2pk` succeeds
- [ ] CMR starts with `0fb66ec0`
- [ ] Address starts with `tex1psd7`
- [ ] `./scripts/fund.sh p2pk` returns a faucet txid
- [ ] Funding tx visible on https://blockstream.info/liquidtestnet/
- [ ] `./scripts/spend.sh p2pk` completes dry run (raw tx in `artifacts/p2pk.spend.raw`)
- [ ] `./scripts/spend.sh p2pk --broadcast` returns a spend txid
- [ ] Spend tx visible on explorer
- [ ] `./scripts/attack.sh p2pk` prints `SUCCESS: Contract rejected` or `SUCCESS: Network rejected`

## Contract 3: Charm

- [ ] `./scripts/compile.sh charm` succeeds
- [ ] CMR starts with `d2b4a35e`
- [ ] Address starts with `tex1p5mlw`
- [ ] `artifacts/charm.info.json` contains a long `commit_decode` with covenant jets

## Reference values

| Contract | CMR (prefix) | Testnet address (prefix) |
|----------|--------------|--------------------------|
| always_true | `c40a1026…` | `tex1p9jcv…` |
| p2pk | `0fb66ec0…` | `tex1psd7…` |
| charm | `d2b4a35e…` | `tex1p5mlw…` |

If your values match these prefixes, your toolchain is producing the expected programs.

## All-in-one demo

- [ ] `./scripts/demo.sh --broadcast` completes without error
- [ ] Explorer shows both funding and spend transactions
