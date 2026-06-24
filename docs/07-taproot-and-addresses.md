# Taproot, NUMS, Script Paths, and Simplicity Addresses

A from-scratch guide. No prior Taproot knowledge assumed.

---

## Part 1 — The problem Taproot solves

### Before Taproot: many ways to lock coins

Bitcoin (and Liquid) outputs can be locked with **scripts**. Historically:

- “Pay to public key hash” (P2PKH)
- “Pay to script hash” (P2SH)
- Different patterns for multisig, timelocks, etc.

Each pattern had a **different address format** and often **revealed the full script** when you spent — bad for privacy and efficiency.

### Taproot’s idea (activated on Bitcoin 2021, used on Liquid)

**Make most outputs look like a single public key**, even when several spending conditions exist underneath.

Benefits:

- **Privacy:** only the branch you use is revealed
- **Efficiency:** key-path spends are compact
- **Flexibility:** many conditions hidden in a Merkle tree of scripts

Simplicity on Liquid uses **Taproot’s script-path** mechanism.

---

## Part 2 — Two ways to spend a Taproot output

Every Taproot output has two conceptual paths:

```mermaid
flowchart LR
    UTXO["Taproot UTXO"]
    KeyPath["Key path\n(sign with internal key)"]
    ScriptPath["Script path\n(reveal script + Merkle proof)"]

    UTXO --> KeyPath
    UTXO --> ScriptPath
```

| Path | How you spend | Who uses it |
|------|----------------|-------------|
| **Key path** | Sign with one private key (like normal Taproot payment) | Simple payments |
| **Script path** | Reveal a **script leaf** + Merkle proof; satisfy that script’s rules | Multisig, timelocks, **Simplicity** |

**Simplicity contracts use script path** — the program runs when you spend via script path.

---

## Part 3 — What is the “internal key”?

Taproot combines:

1. An **internal public key** (32 bytes, x-only)
2. A **Merkle root** of optional **script leaves**

Into one **output public key** (what the address commits to).

Formula (simplified):

```
output_key = internal_key + tweak · H(internal_key || merkle_root)
```

Spenders see only `output_key` on-chain until they choose script path and reveal more.

---

## Part 4 — NUMS — why Simplicity uses a fixed “unspendable” internal key

For Simplicity demos you see this constant everywhere:

```
50929b74c1a04954b78b4b6035e97a5e078a5a0f28ec96d547bfee9ace803ac0
```

This is a **NUMS point** (“Nothing Up My Sleeve”):

- A public key chosen **deterministically** so **nobody knows a corresponding private key**
- Purpose: **disable key-path spending**

If you used a normal internal key someone held, they could **bypass your Simplicity program** by signing the key path.

With NUMS:

- Key path is **provably impossible**
- **Every spend must use script path** → Simplicity (or another script leaf) **must** run

**Teaching line:**

> NUMS is not part of your business logic. It’s a padlock on the “easy exit” so everyone goes through the Simplicity door.

---

## Part 5 — Script leaves and the Merkle tree

Taproot can commit to **many scripts** at once, organized as a **Merkle tree**:

```mermaid
flowchart BT
    Root["Merkle root"]

    BranchA["Hash(Leaf A)"]
    BranchB["Hash(Leaf B)"]

    LeafSim["Leaf: Simplicity program"]
    LeafState["Leaf: optional state data"]

    LeafSim --> BranchA
    LeafState --> BranchB
    BranchA --> Root
    BranchB --> Root
```

Each **leaf** is a spending condition:

- **Simplicity leaf:** your compiled program (identified by CMR / tapleaf hash)
- **Optional data leaf:** e.g. state commitment in `charm.simf`

When spending:

1. You reveal **one leaf** (e.g. Simplicity + witness)
2. You provide a **Merkle path** proving that leaf is in the tree
3. Network checks path against the committed root

**Privacy:** observers see only the leaf you used, not the other branches.

---

## Part 6 — Script path spend step-by-step

```mermaid
sequenceDiagram
    participant User
    participant Network

    User->>Network: Transaction spending Taproot UTXO
    Note over User: Includes script path spend
    User->>Network: Simplicity program + witness
    User->>Network: Merkle proof for script leaf
    User->>Network: Internal key NUMS
    Network->>Network: Rebuild Merkle root
    Network->>Network: Verify output_key matches
    Network->>Network: Run Simplicity program
    alt Program succeeds
        Network->>Network: Accept spend
    else Program fails
        Network->>Network: Reject spend
    end
```

---

## Part 7 — How a Simplicity address is generated

This connects compile → address → funding.

### Step 1 — Compile SimplicityHL

```bash
simc contracts/p2pk.simf -a contracts/p2pk.args
```

You get:

- **Program** (base64)
- **CMR** (fingerprint of program tree)

### Step 2 — Tapleaf hash

The Simplicity program becomes a **Taproot script leaf** (`tapleaf_hash` in jets / tooling).

### Step 3 — Merkle tree

- Often: one leaf = program  
- Stateful contracts: program leaf + **state leaf** → `build_tapbranch`

### Step 4 — Tweak internal key

```
tweaked_key = build_taptweak(NUMS_internal_key, merkle_root)
```

(Jets: `build_taptweak`, `build_tapbranch` — see `charm.simf`.)

### Step 5 — Encode as address

Tooling wraps tweaked key as **SegWit v1** → Bech32m:

- Liquid testnet: `tex1…`
- Liquid mainnet: `ex1…`

```bash
hal-simplicity simplicity info "$PROGRAM" | jq .liquid_testnet_address_unconf
```

### End-to-end diagram

```mermaid
flowchart TD
    Simf[".simf source"]
    Simc["simc"]
    CMR["CMR"]
    TapLeaf["Tapleaf hash"]
    Merkle["Merkle root\n+ optional state leaf"]
    NUMS["NUMS internal key"]
    Tweak["Tweaked output key"]
    Addr["tex1... address"]

    Simf --> Simc --> CMR --> TapLeaf --> Merkle
    NUMS --> Tweak
    Merkle --> Tweak
    Tweak --> Addr
```

**Funding:** send tLBTC to `tex1…` → coins locked under that commitment.  
**Spending:** build tx that spends via script path with program + witness.

---

## Part 8 — Same program, different addresses (state)

For **P2PK**, one program → one address (for given params).

For **charm** (covenant with state):

- Same Simplicity **program**
- Different **`witness::STATE`** → different Merkle tree → **different address**

That’s why `hal-simplicity simplicity info` accepts `-s <32-byte hex state>`.

Initial fund uses state all zeros:

```bash
hal-simplicity simplicity info "$PROGRAM" \
  -s 0000000000000000000000000000000000000000000000000000000000000000
```

After an update, the next UTXO lives at a **new** `tex1…` — same code, new state commitment.

---

## Part 9 — Glossary

| Term | Meaning |
|------|---------|
| **Taproot** | Output type that hides scripts behind one public key |
| **Internal key** | Public key combined with Merkle root to form output key |
| **NUMS** | Internal key with no known private key — disables key path |
| **Script leaf** | One spending condition in the Taproot tree |
| **Script path** | Spend by revealing and satisfying a script leaf |
| **Merkle root** | Hash committing to all script leaves |
| **CMR** | Simplicity program’s commitment hash (program leaf content) |
| **tex1…** | Human-readable Liquid testnet address encoding the output key |

---

## Part 10 — What to say in one minute

> Taproot lets one address hide many spending rules. Simplicity uses the **script path**: you reveal your program and witness, and the network runs it. We set the internal key to **NUMS** so nobody can bypass the program by ordinary signing. The **address** you fund is derived from NUMS + a Merkle root that includes your program’s **CMR**. Compile → get `tex1…` → send coins there → spend with program + witness on script path.

---

## See also

- [02-p2pk.md](02-p2pk.md) — hands-on fund and spend
- [03-charm.md](03-charm.md) — state in the Taproot tree
- [06-wallets-and-contracts.md](06-wallets-and-contracts.md) — who holds program bytes at spend time
- [BIP 341 Taproot](https://github.com/bitcoin/bips/blob/master/bip-0341.mediawiki)
