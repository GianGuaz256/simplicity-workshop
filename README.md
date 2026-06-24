# Simplicity Workshop: Follow-Along Lesson

Self-contained hands-on lesson for the **Plan B School Simplicity Tech** workshop. Clone this folder, install the toolchain, and follow the three contracts step by step on **Liquid testnet**.

**Testnet only.** The private keys in this lesson are public test vectors. Never use them on mainnet.

## Quick start

```bash
cd lesson
bash setup.sh
bash preflight.sh
cp .env.example .env
chmod +x scripts/*.sh
```

## The three contracts

| # | Contract | What you do | Guide |
|---|----------|-------------|-------|
| 1 | `always_true` | Compile only, see `JA==` and the CMR | [docs/01-always-true.md](docs/01-always-true.md) |
| 2 | `p2pk` | Compile → fund → spend (live on testnet) | [docs/02-p2pk.md](docs/02-p2pk.md) |
| 3 | `charm` | Compile → inspect covenant program | [docs/03-charm.md](docs/03-charm.md) |

## Commands at a glance

```bash
# Contract 1
./scripts/compile.sh always_true

# Contract 2 (full flow)
./scripts/compile.sh p2pk
./scripts/fund.sh p2pk
./scripts/spend.sh p2pk
./scripts/spend.sh p2pk --broadcast

# Contract 3
./scripts/compile.sh charm

# Full P2PK flow in one command
./scripts/demo.sh --broadcast
```

## Folder layout

```
lesson/
├── README.md
├── setup.sh
├── preflight.sh
├── contracts/
├── scripts/
├── artifacts/
└── docs/
```

## Documentation

1. [Getting started](docs/00-getting-started.md): prerequisites, setup, safety
2. [Contract 1: Always true](docs/01-always-true.md)
3. [Contract 2: P2PK](docs/02-p2pk.md)
4. [Contract 3: Charm covenant](docs/03-charm.md)
5. [Test checklist](docs/04-test-checklist.md): verify everything worked
6. [Troubleshooting](docs/05-troubleshooting.md)
7. [Wallets & contracts](docs/06-wallets-and-contracts.md): how spending works without a Simplicity-native wallet
8. [Taproot & addresses](docs/07-taproot-and-addresses.md): NUMS, script path, how `tex1…` is derived
9. [Covenants history](docs/08-covenants-history.md): Bitcoin covenant problem and solutions

## Useful links

- Faucet: https://liquidtestnet.com/faucet
- Explorer: https://blockstream.info/liquidtestnet/
- Simplicity docs: https://docs.simplicity-lang.org/

## Test keys (Alice = 1·G)

```
Private: 0000000000000000000000000000000000000000000000000000000000000001
Public:  79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798
NUMS:    50929b74c1a04954b78b4b6035e97a5e078a5a0f28ec96d547bfee9ace803ac0
```
