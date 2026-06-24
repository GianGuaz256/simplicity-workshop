# Covenants on Bitcoin — History, Problem, and Solutions

A deeper guide for presenters who want context beyond “Simplicity can read transaction outputs.”

---

## Part 1 — What is a covenant?

### Ordinary lock (what Bitcoin has always done well)

> “You may spend this coin **if** you prove X about **this input**.”

Examples:

- Signature matches pubkey (P2PK / P2WPKH)
- Hash preimage revealed (HTLC hash lock)
- Timelock satisfied (CLTV / CSV)

The script checks **witness data** and sometimes **time/height**. It does **not** fully control **where coins go next**.

### Covenant (what people want for advanced finance)

> “You may spend this coin **only if** the **rest of the transaction** (especially **outputs**) satisfies rules Y.”

Examples:

- “All value must go to an **updated copy** of this contract” (vault)
- “Output 0 must pay exactly 1 BTC to this script hash”
- “No more than 2 outputs; output 1 is fee only”
- “This input may only be spent if it creates a specific payment channel update”

**Intuition:** the coin **carries rules about its own future movement** — like a smart escrow that survives across transactions.

---

## Part 2 — Why Bitcoin Script struggled

### The “fundamental opcode” gap

Classic Bitcoin Script is **stack-based** and **input-focused**. Historically it had **no general way** to inspect arbitrary **outputs** of the spending transaction.

Developers wanted opcodes like “check output #0 has this script and value.” Various proposals were discussed for years; none became standard on Bitcoin mainnet in full generality.

### What Script *can* do (and what Lightning built on)

- **CHECKLOCKTIMEVERIFY / CHECKSEQUENCEVERIFY** — time rules
- **CHECKMULTISIG** — multisig
- **Hash locks** — HTLC pattern

Lightning and similar protocols use **Script + off-chain state + penalty transactions** — not full on-chain covenants for every hop.

### Early naming: “covenants” in Bitcoin discourse

Researchers and devs (e.g. Mike Hearn-era discussions, later **Russell O’Connor**, **Andrew Poelstra**, **Jeremy Rubin**, **Pieter Wuille** and others) used **covenant** to mean:

**Transaction outputs must satisfy constraints enforced by the spending condition.**

This became a **research thread** separate from “just add more opcodes.”

---

## Part 3 — Timeline (high level)

| Era | Development |
|-----|-------------|
| **2010s** | Script limits, soft-fork politics, recognition that **output inspection** enables vaults/channels but is hard to add safely |
| **2017–2019** | **MAST / Taproot** research — hide multiple scripts; improves privacy & efficiency; **not** full covenants alone |
| **2019–2021** | **Taproot activates** (Bitcoin 2021) — foundation for script-path spends (Simplicity uses this on Liquid) |
| **2020s** | **CTV (OP_CHECKTEMPLATEVERIFY)** proposal — commit to fixed output template; simpler subset of covenants |
| **2020s** | **APO (ANYPREVOUT)** and related — for Lightning-style eltoo / flexible spends; different axis than full covenants |
| **2010s–now** | **Simplicity** research (Blockstream / O’Connor et al.) — typed language + **transaction introspection jets** |
| **2024–2026** | **Simplicity on Liquid testnet → mainnet** — full introspection in production on a Bitcoin sidechain |
| **2020s** | **Simplicity Unchained** — oracle co-signs if Simplicity passes; Bitcoin testnet4 without full consensus merge |
| **Ongoing** | Bitcoin **Testnet4** Simplicity activation path; mainnet Bitcoin still evolving |

This is a **decade-long** story: the need was clear early; **safe, expressive** on-chain enforcement took language + soft-fork + tooling.

---

## Part 4 — Major solution families

### 1. Soft-fork new opcodes (Script extensions)

**Examples:** `OP_CHECKOUTPUT`, CTV, APO.

| Pros | Cons |
|------|------|
| Fits existing Script ecosystem | Each opcode adds consensus risk |
| Some patterns are simple (CTV vaults) | Limited expressiveness per opcode |
| No new language | Composing many opcodes gets brittle |

**CTV (CheckTemplateVerify)** — commit to a **hash of outputs** (template). Good for vaults, payment pools; **not** a full programming model.

---

### 2. Simplicity (expressive covenants + proofs)

Simplicity programs call **jets** that read the **current transaction**:

- `output_script_hash(i)`, `output_value(i)`, `input_script_hash(i)`, `num_outputs()`, etc.

Plus **Taproot state** (`load` / `store` in `charm.simf`) for multi-step protocols.

| Pros | Cons |
|------|------|
| Strong typing, bounded cost, formal spec | New language & tooling |
| Rich covenant logic | Requires network activation |
| Works today on **Liquid** | Bitcoin mainnet still rolling out |

**This is the “full program reads the tx” approach.**

---

### 3. Layer 2 (off-chain state)

Lightning, Liquid federations, hosted protocols.

| Pros | Cons |
|------|------|
| Works on Bitcoin today | Different trust / liveness model |
| High throughput | Not the same as L1 covenant for every use case |

---

### 4. Oracle / co-signing bridges (**Simplicity Unchained**)

[Simplicity Unchained](https://github.com/BlockstreamResearch/simplicity-unchained) runs Simplicity **off-chain**; if it passes, a service **co-signs** (e.g. 2-of-2) a Bitcoin transaction.

| Pros | Cons |
|------|------|
| Experiment on **Bitcoin testnet** before full merge | Trust the oracle / co-signer |
| Demonstrates Simplicity value early | Not pure “consensus-only” enforcement |
| Web demo, no local node | Different security model |

Inspired by **Smart Contracts Unchained** (ZmnSCPxj, 2019) — separate signing oracle from consensus.

---

### 5. BitVM-style and other research directions

**BitVM** (and follow-ups) use fraud proofs + off-chain computation for **different** trust models — not the same as Simplicity L1 verification, but part of the “what can Bitcoin do?” landscape.

Worth a footnote in talks: **multiple paradigms** (L1 program, L2, oracle, fraud proofs) solve **different** parts of “smart contracts on Bitcoin.”

---

## Part 5 — The `charm` / “Third Time’s the Charm” story in covenant terms

Your workshop covenant demonstrates:

| Mechanism | Covenant role |
|-----------|----------------|
| **`load(state)`** | Input must be locked with **this** state commitment |
| **`update` + `store(new_state)`** | Output 0 must be **same program, next state** — coins stay in covenant |
| **`num_outputs == 2`** | No leaking value to extra addresses |
| **`withdraw` when count ≥ 2** | After N steps, **exit** allowed to arbitrary destination |

**Lending analogy (for slides):**

- **Fund** = collateral locked in covenant  
- **Update** = allowed state transition (payment epoch, partial step) — still owned by contract  
- **Withdraw** = conditions met; user takes collateral out  

This is **only possible** because the program reads **output script hashes** — classic Script couldn’t express `store()` cleanly.

---

## Part 6 — Politics and “why so long?”

Bitcoin changes slowly **on purpose**:

1. **Consensus risk** — every node must execute identically  
2. **Soft-fork coordination** — miners, users, ecosystem  
3. **Expressiveness vs simplicity** — CTV debates showed community splits on **how much** covenant power belongs in Script  
4. **Better to ship a language with bounds** — Simplicity argues: don’t add dozens of ad-hoc opcodes; add one **verifiable** model

Liquid as sidechain allowed **earlier production** without waiting for Bitcoin mainnet politics.

---

## Part 7 — Comparison table for one slide

| Approach | Enforced by | Expressiveness | Live on Bitcoin L1? |
|----------|-------------|----------------|---------------------|
| P2PK / HTLC Script | Consensus | Low | Yes |
| Taproot + Script leaves | Consensus | Medium | Yes |
| CTV / template covenants | Consensus | Medium (templates) | Proposed / debated |
| Simplicity + introspection | Consensus | High | Liquid yes; Bitcoin in progress |
| Lightning / L2 | Off-chain protocol | High (off-chain) | Yes |
| Simplicity Unchained | Oracle + multisig | High (gated) | Testnet demo |

---

## Part 8 — Suggested narrative for your talk (2 minutes)

1. **Bitcoin nailed authorization** — “prove you’re allowed to spend.”  
2. **Finance needs continuation** — “spend only if the **next** transaction shape is correct.” That’s **covenants**.  
3. **Script couldn’t say enough** about outputs — years of proposals (CTV, APO, research).  
4. **Taproot (2021)** — better packaging of scripts; foundation for Simplicity script path.  
5. **Simplicity on Liquid (now)** — programs **read the tx**; `charm` shows multi-step vaults.  
6. **Bitcoin path** — Testnet4 + Unchained as bridge; mainnet activation is the next chapter.  

**Closing line:**

> Covenants aren’t one opcode — they’re a **capability**. Simplicity brings that capability with a **bounded, verifiable** language; Liquid is where we prove it in production first.

---

## Part 9 — Further reading

- [Simplicity technical report](https://github.com/BlockstreamResearch/simplicity/blob/pdf/Simplicity-TR.pdf) — formal model + introspection  
- [BIP 341 Taproot](https://github.com/bitcoin/bips/blob/master/bip-0341.mediawiki)  
- [Simplicity Unchained repo](https://github.com/BlockstreamResearch/simplicity-unchained)  
- [07-taproot-and-addresses.md](07-taproot-and-addresses.md) — NUMS and address generation  
- [03-charm.md](03-charm.md) — workshop covenant hands-on  

---

## Part 10 — FAQ for sharp students

**Q: Are covenants “bad” because they reduce fungibility?**  
A: They’re a tool. Some designs (recursive covenants) are controversial; bounded vault patterns are widely seen as useful. Community debate is real.

**Q: Does Simplicity on Liquid help Bitcoin?**  
A: Yes — same language, tooling, and proof ideas migrate; Liquid is production testbed.

**Q: Is Unchained “cheating”?**  
A: It’s a **different trust model** — useful for demos and hybrid products, not a replacement for consensus-enforced Simplicity.

**Q: How does this relate to Ethereum?**  
A: Ethereum accounts mutate global state; Bitcoin covenants ** constrain UTXO flows**. Different model, different trade-offs (see [10-solidity-vs-simplicity.md](../../docs/10-solidity-vs-simplicity.md) in the main repo if present).
