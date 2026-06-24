#!/usr/bin/env bash
# Build, sign, finalize, and optionally broadcast a contract spend.
# Usage: ./scripts/spend.sh [contract] [--broadcast]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
load_env
require_tools

CONTRACT="${1:-p2pk}"
BROADCAST="${BROADCAST:-0}"
UTXO="${UTXO:-}"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

PROGRAM_SOURCE="${CONTRACTS_DIR}/${CONTRACT}.simf"
ARGS_FILE="${CONTRACTS_DIR}/${CONTRACT}.args"
WITNESS_TEMPLATE="${CONTRACTS_DIR}/${CONTRACT}.wit"
INFO_FILE="${ARTIFACTS_DIR}/${CONTRACT}.info.json"

if [[ -z "$UTXO" && -f "${ARTIFACTS_DIR}/${CONTRACT}.utxo" ]]; then
    UTXO=$(cat "${ARTIFACTS_DIR}/${CONTRACT}.utxo")
fi

if [[ -z "$UTXO" ]]; then
    echo "Set UTXO=txid:vout or run ./scripts/fund.sh first" >&2
    exit 1
fi

if [[ ! -f "$WITNESS_TEMPLATE" ]]; then
    echo "Contract ${CONTRACT} has no .wit file, spending not supported." >&2
    exit 1
fi

TXID="${UTXO%%:*}"
VOUT="${UTXO##*:}"

DEST="${DESTINATION_ADDRESS:-tlq1qq2g07nju42l0nlx0erqa3wsel2l8prnq96rlnhml262mcj7pe8w6ndvvyg237japt83z24m8gu4v3yfhaqvrqxydadc9scsmw}"
DEST=$(get_unconfidential "$DEST")

SEND_SATS="${SEND_SATS:-99900}"
FEE_SATS="${FEE_SATS:-100}"
SEND_BTC=$(awk -v sats="$SEND_SATS" 'BEGIN { printf "0.%08d", sats }')
FEE_BTC=$(awk -v sats="$FEE_SATS" 'BEGIN { printf "0.%08d", sats }')

if [[ ! -f "$INFO_FILE" ]]; then
    bash "${SCRIPT_DIR}/compile.sh" "$CONTRACT"
fi
CMR=$(jq -r .cmr "$INFO_FILE")
COMPILED=$(cat "${ARTIFACTS_DIR}/${CONTRACT}.program.b64")

echo "==> Waiting for funding tx ${TXID}"
wait_for_tx "$TXID"
fetch_vout "$TXID" "$VOUT" "${TMPDIR}/funding-vout.json"
HEX=$(jq -r .scriptpubkey "${TMPDIR}/funding-vout.json")
ASSET=$(jq -r .asset "${TMPDIR}/funding-vout.json")
VALUE=$(jq -r .value "${TMPDIR}/funding-vout.json")
VALUE_BTC=$(sats_to_btc "$VALUE")

echo "==> Creating PSET"
PSET=$("$HAL" simplicity pset create \
    "[ { \"txid\": \"${TXID}\", \"vout\": ${VOUT} } ]" \
    "[ { \"${DEST}\": ${SEND_BTC} }, { \"fee\": ${FEE_BTC} } ]" | jq -r .pset)

echo "==> Attaching Simplicity input metadata"
PSET=$("$HAL" simplicity pset update-input "$PSET" "$VOUT" \
    -i "${HEX}:${ASSET}:${VALUE_BTC}" -c "$CMR" -p "$INTERNAL_KEY" | jq -r .pset)

echo "==> Signing with Alice's key"
SIG=$("$HAL" simplicity sighash "$PSET" "$VOUT" "$CMR" -x "$PRIVKEY_ALICE" | jq -r .signature)
echo "Signature: ${SIG}"

cp "$WITNESS_TEMPLATE" "${TMPDIR}/witness.wit"
if [[ "$(uname)" == "Darwin" ]]; then
    sed -i '' "s/0x[0-9a-f]*/0x${SIG}/" "${TMPDIR}/witness.wit"
else
    sed -i "s/0x[0-9a-f]*/0x${SIG}/" "${TMPDIR}/witness.wit"
fi

echo "==> Recompiling with witness"
if [[ -f "$ARGS_FILE" ]]; then
    COMPILED_JSON=$("$SIMC" --json "$PROGRAM_SOURCE" -a "$ARGS_FILE" -w "${TMPDIR}/witness.wit")
else
    COMPILED_JSON=$(compile_with_witness "$PROGRAM_SOURCE" "${TMPDIR}/witness.wit")
fi
PROGRAM=$(echo "$COMPILED_JSON" | jq -r .program)
WITNESS=$(echo "$COMPILED_JSON" | jq -r .witness)

echo "==> Finalizing and extracting raw tx"
PSET=$("$HAL" simplicity pset finalize "$PSET" "$VOUT" "$PROGRAM" "$WITNESS" | jq -r .pset)
RAW_TX=$("$HAL" simplicity pset extract "$PSET" | jq -r)

echo "$RAW_TX" > "${ARTIFACTS_DIR}/${CONTRACT}.spend.raw"
echo "Raw tx saved to artifacts/${CONTRACT}.spend.raw"

if [[ "$BROADCAST" == "1" || "${2:-}" == "--broadcast" ]]; then
    echo "==> Broadcasting"
    SPEND_TXID=$(broadcast_tx "$RAW_TX")
    echo "Spend txid: ${SPEND_TXID}"
    echo "${SPEND_TXID}" > "${ARTIFACTS_DIR}/${CONTRACT}.spend.txid"
    echo "Explorer: https://blockstream.info/liquidtestnet/tx/${SPEND_TXID}"
else
    echo "Dry run complete. Re-run with BROADCAST=1 or --broadcast to submit."
fi
