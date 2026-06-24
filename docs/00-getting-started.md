# Getting Started

Follow this guide before working through the three contracts.

## Prerequisites

Install on your machine:

| Tool | Purpose |
|------|---------|
| **Rust + cargo** (1.86+) | Builds `simc` and `hal-simplicity` |
| **git** | Clones toolchain sources during setup |
| **jq** | Parses JSON from compiler and hal output |
| **curl** | Faucet and block explorer API |

Internet access is required for Liquid testnet (faucet + Esplora).

## Clone and enter the lesson folder

```bash
git clone <this-repo>
cd simplicity-lesson/lesson
```

Everything in this lesson is **self-contained** inside the `lesson/` folder. You do not need to use files from the parent repo.

## Install the toolchain

```bash
bash setup.sh
```

This builds and installs two binaries into `~/.cargo/bin`:

- `simc-workshop`: SimplicityHL compiler
- `hal-simplicity-workshop`: inspect, build PSETs, sign, broadcast

First run takes about 5-10 minutes (compiling Rust). Subsequent runs are faster if sources are already cached in `lesson/.toolchain-src/`.

## Verify your environment

```bash
bash preflight.sh
```

You should see `All good! You're ready to follow the lesson.` If anything fails, fix it before continuing (see [05-troubleshooting.md](05-troubleshooting.md)).

## Configure environment

```bash
cp .env.example .env
```

Defaults work without changes. The file sets Alice's test private key and the NUMS internal key used for Taproot script-path spends.

## Safety

- All flows use **Liquid testnet** (tLBTC), coins have no value.
- Private keys are **well-known secp256k1 test vectors** published in this repo.
- **Do not reuse these keys on mainnet or with real funds.**

## What you'll do

1. **[Contract 1: Always true](01-always-true.md)**: compile the smallest program; learn about CMR.
2. **[Contract 2: P2PK](02-p2pk.md)**: compile, fund, and spend live on testnet.
3. **[Contract 3: Charm](03-charm.md)**: compile a covenant; inspect the program tree.

When finished, use the **[test checklist](04-test-checklist.md)** to confirm everything worked.

## Useful URLs

- **Faucet:** https://liquidtestnet.com/faucet
- **Explorer:** https://blockstream.info/liquidtestnet/
- **Simplicity docs:** https://docs.simplicity-lang.org/
