# Contract 3: Third Time's the Charm (Covenant)

A covenant that counts transactions and only allows withdrawal after three covenant steps. You will **compile and inspect**, spending this contract live requires a multi-step protocol and is not part of this lesson.

## What the contract does

Open `contracts/charm.simf`. At a high level:

- **State** is committed in the Taproot tree of the address (not in a database).
- Each **update** transaction must send coins back to the same contract with counter + 1.
- **Withdraw** is allowed only when counter ≥ 2.
- The contract uses **transaction introspection** jets to verify inputs/outputs match expected state.

Key functions:

| Function | Role |
|----------|------|
| `load(state)` | Prove the input UTXO was funded with this state |
| `store(new_state)` | Prove the output commits to the updated state |
| `update(sig, state)` | Signed path: increment counter, send to self |
| `withdraw(sig, state)` | Signed path: allow exit when counter ≥ 2 |

The witness chooses `update` vs `withdraw` via `witness::UPDATE_OR_WITHDRAW`.

## Step 1: Compile

```bash
./scripts/compile.sh charm
```

Expected:

```
Contract: charm
CMR:      d2b4a35ee6832bea5a146c5a7d653178e76d7d4ebdfd22ae558ea43e7eade04f
Address:  tex1p5mlw2mswf2tzp2dq5dq3ssvttxag47aw6tqx7gal7eskd06s704q598w59
```

## Step 2: Inspect the decode tree

```bash
hal-simplicity-workshop simplicity info "$(cat artifacts/charm.program.b64)" | jq '{cmr, type_arrow, commit_decode}'
```

The `commit_decode` field is long, it shows the full combinator tree. Look for jets such as:

- `jet_tapleaf_hash`, `jet_build_tapbranch`, `jet_build_taptweak`: state commitment in Taproot
- `jet_increment_64`: counter increment
- `jet_output_script_hash`, `jet_num_outputs`: transaction introspection
- `jet_bip_0340_verify`: signature check

Same fundamental shape as P2PK, a tree of combinators and jets, just much larger.

## Base address vs state-committed address

The address printed by `compile.sh` / `hal simplicity info` is the **base program address**: a Taproot output with the NUMS internal key and a single leaf equal to this program's CMR.

For this covenant, the **real funding address** also commits to **state** (e.g. counter = 0) by combining:

1. The program's tapleaf (CMR)
2. A second tapleaf = `sha256(state_value)`

into a tapbranch, then taptweaking onto NUMS.

So:

- **Program and CMR never change** across state updates.
- **The address changes** every time the counter updates, state lives in the Taproot commitment, not in contract storage.

Computing the state-committed address requires running the contract's own hashing logic (see `script_hash_for_input_script` in the source). This lesson stops at compile and inspect.

## What you should understand

1. **Covenants** control *how* money moves over time, not just *who* signed once.
2. **State without a database**: the chain *is* the database; "current state" = which address holds the live UTXO.
3. **load/store**: read current state / enforce next state on every spend.
4. **Witness branches**: one program, multiple allowed behaviors (update vs withdraw).

## Next

Use the **[test checklist](04-test-checklist.md)** to verify all three contracts, or read **[troubleshooting](05-troubleshooting.md)** if something failed.
