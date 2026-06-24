# How Wallets Interact With Simplicity Contracts

This doc answers: *If a wallet doesn’t “know” the contract, how can it ever spend coins locked by one?* And: *Could WalletConnect or something similar be the transport layer?*

---

## Start with what a wallet actually sees

When coins sit in a **Simplicity contract**, the blockchain stores:

- A **UTXO** (an unspent output): amount, asset, and a **locking script** (hidden behind a Taproot address like `tex1…`).
- It does **not** store your `.simf` source file.
- It does **not** store a friendly name like “P2PK contract v1”.

A generic wallet (Blockstream Green, etc.) can:

- Show: “You received 0.001 L-BTC at address `tex1…`”
- **Not** automatically know: “This UTXO requires Simplicity program X with witness Y”

So the wallet is not stupid — it’s **missing metadata** that only the developer (or your app) has.

---

## What is required to spend a Simplicity UTXO?

To unlock the coins, someone must submit a transaction that includes:

| Piece | Who usually has it |
|-------|-------------------|
| The **compiled program** (base64 / bytes) | Developer, dApp, or wallet with Simplicity support |
| The **witness** (signature, preimage, state, branch choice) | Signer at spend time |
| A **correctly built transaction** (inputs, outputs, fees) | Wallet or `hal-simplicity` / LWK / Simplex |
| The **private key** (if the contract checks a signature) | User’s signer |

The network then:

1. Verifies the Taproot script path
2. Checks the program’s **CMR** matches what was committed
3. Runs the program with the witness → must succeed

**Key insight:** Spending is not “the wallet guessing the contract.” Something **must supply the program + witness** to the wallet or to the network.

---

## Three models for how a wallet can spend

### Model A — Simplicity-native wallet (all-in-one)

The wallet **stores** (or derives) contract metadata:

- Program bytes or CMR + cached program
- Which witness fields are needed
- How to build the PSET / tx

Examples of direction: LWK-based apps, future Green/Simplex integrations.

```
User → Simplicity-aware wallet → builds tx + witness → broadcasts
```

**Pros:** Best UX, no extra apps.  
**Cons:** Wallet must implement Simplicity; heavier engineering.

---

### Model B — External builder + wallet as signer (common today)

Your **workshop scripts** are this model:

1. **Off-wallet tooling** (`simc`, `hal-simplicity`) compiles the program and builds a **partial transaction (PSET)**.
2. Tooling computes **what must be signed** (`sighash`).
3. **Signer** (Alice’s private key in `.env`, or a hardware wallet) produces the signature.
4. Tooling **finalizes** and **broadcasts**.

The “wallet” might only be:

- The **destination address** where spent coins go, or
- A **key holder** that signs one step

```
Developer scripts / dApp backend
    → compile + PSET + sighash
    → signer (local key, HW wallet)
    → finalize + broadcast
```

**Pros:** Works now with CLI; clear separation.  
**Cons:** User needs tooling; not one tap in a mobile app yet.

---

### Model C — WalletConnect / similar as **transport** (not magic)

**WalletConnect** (and similar protocols: Keplr direct, MetaMask Snaps patterns, etc.) are **communication layers**:

- dApp says: “Please sign **this exact hash**” or “Approve **this PSBT/PSET**”
- Wallet shows human-readable summary (when possible)
- Wallet returns signature — **private key never leaves wallet**

For Simplicity, WalletConnect would **not** replace the need for contract bytes. It would transport:

| Over the wire | Role |
|---------------|------|
| Partial tx / PSET (hex or JSON) | “Here is the spend we’re proposing” |
| Program + witness placeholders | “Fill signature here” |
| Optional: contract label, explorer link | UX |

Flow:

```mermaid
sequenceDiagram
    participant App as Simplicity dApp
    participant WC as WalletConnect
    participant Wallet as User wallet

    App->>App: Compile program, build PSET
    App->>WC: Request sign PSET input 0
    WC->>Wallet: Show tx summary
    Wallet->>Wallet: Sign sighash
    Wallet->>WC: Return signature
    WC->>App: Signature
    App->>App: Attach witness, finalize, broadcast
```

**WalletConnect is not “knowing the contract.”** It’s **carrying** a pre-built spend request and signatures between app and wallet.

You still need an app/service that:

- Knows which `.simf` / program applies to that UTXO
- Builds the spend correctly

**Pros:** Hardware wallet security, familiar Web3 pattern.  
**Cons:** dApp must be Simplicity-competent; wallet must support PSBT/PSET signing on Liquid.

---

## Where does “knowing the contract” live?

| Location | What’s stored |
|----------|----------------|
| **On-chain** | CMR / script commitment only (fingerprint, not source) |
| **Your repo** | `.simf`, `.args`, `.wit`, `artifacts/*.b64` |
| **Indexers / explorers** | Tx history, addresses — usually not full program |
| **Wallet database** | Optional: “UTXO X → program Y” if wallet is Simplicity-aware |
| **dApp backend** | Common pattern: “user deposited to contract ID 42” + store program server-side |

For **stateful covenants** (`charm`), the app must also track **state** (e.g. counter = 1) and the **current address** — because each state has a different `tex1…`.

---

## Could tokens (assets) change the story?

On Liquid, a UTXO holds an **asset** (L-BTC or issued token) + amount.

- The wallet always sees asset ID + amount at the UTXO level (or commitments in CT).
- **Spending rules** are still the Simplicity program on that UTXO.
- Issued tokens don’t remove the need for program + witness — they add asset fields to the tx builder.

---

## Practical summary for your presentation

**Slide line:**

> A wallet doesn’t infer Simplicity rules from the address alone. Either the wallet is Simplicity-native, or an **app builds the spend** and the wallet **signs** it. WalletConnect-style protocols are a **transport** for PSBTs/PSETs and signatures — not a substitute for having the program.

**Workshop tie-in:**

- Students **are** the “app” when they run `./scripts/spend.sh`
- Alice’s key **is** the signer
- Blockstream explorer **verifies** the result on-chain

---

## Further reading

- [LWK (Liquid Wallet Kit)](https://github.com/Blockstream/lwk) — library path for wallet integrators
- [SimplicityHL Quickstart](https://docs.simplicity-lang.org/getting-started/quickstart/) — official spend flow
- [07-taproot-and-addresses.md](07-taproot-and-addresses.md) — how addresses relate to programs
