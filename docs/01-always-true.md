# Contract 1: Always True

The smallest possible Simplicity contract. You will **compile only**, no funding or spending.

## What the contract does

Open `contracts/always_true.simf`:

```rust
fn main() {
    ()
}
```

It always succeeds, a box with no lock. Useless for security, but perfect for seeing what compilation produces.

## Step 1: Compile

From the `lesson/` directory:

```bash
./scripts/compile.sh always_true
```

Or with the raw compiler:

```bash
simc-workshop --json contracts/always_true.simf
```

## Expected output

```json
{
  "program": "JA==",
  "witness": null,
  "abi_meta": null,
  "cmr": "c40a10263f7436b4160acbef1c36fba4be4d95df181a968afeab5eac247adff7"
}
```

Key fields:

| Field | Meaning |
|-------|---------|
| `program: "JA=="` | The entire compiled program (base64). Three characters, the Simplicity `unit` combinator. |
| `cmr` | Commitment Merkle Root, a 32-byte fingerprint of the program. **This is what goes on-chain**, not the program bytes. |

The script also prints a Liquid testnet address, for example:

```
Contract: always_true
CMR:      c40a10263f7436b4160acbef1c36fba4be4d95df181a968afeab5eac247adff7
Address:  tex1p9jcvyzkdwdqtf49kta4xpc5g35xkfcexwfsl8v70w2gwttelncyshxjk56
```

Artifacts are saved under `artifacts/always_true.*`.

## Step 2: Inspect the program

```bash
hal-simplicity-workshop simplicity info "JA==" | jq
```

You should see:

```json
{
  "commit_decode": "unit",
  "type_arrow": "1 → 1",
  "cmr": "c40a10263f7436b4160acbef1c36fba4be4d95df181a968afeab5eac247adff7",
  "liquid_testnet_address_unconf": "tex1p9jcvyzkdwdqtf49kta4xpc5g35xkfcexwfsl8v70w2gwttelncyshxjk56"
}
```

- **`commit_decode: "unit"`**: the combinator tree is just the trivial `unit` node.
- **`type_arrow: "1 → 1"`**: valid spend program (unit input → unit output).

## What you should understand

1. A Simplicity contract is a **predicate**, it only answers yes or no to "is this spend allowed?"
2. At **funding**, the chain commits to the **CMR** (hash of the program), not the program itself.
3. At **spend**, you reveal the full program; nodes recompute the CMR and execute it.
4. Even the tiniest program has a unique fingerprint and a derived Taproot address.

## Next

Continue to **[Contract 2: P2PK](02-p2pk.md)** for the full compile → fund → spend flow.
