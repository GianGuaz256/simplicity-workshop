#!/usr/bin/env bash
# Attempt an invalid spend (wrong signature); should fail at finalize or broadcast.
# Usage: ./scripts/attack.sh [contract]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
load_env
require_tools

CONTRACT="${1:-p2pk}"
UTXO="${UTXO:-}"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

# Bob's key (2*G), not authorized for the P2PK Alice contract
PRIVKEY_BOB="0000000000000000000000000000000000000000000000000000000000000002"

PROGRAM_SOURCE="${CONTRACTS_DIR}/${CONTRACT}.simf"
ARGS_FILE="${CONTRACTS_DIR}/${CONTRACT}.args"
WITNESS_TEMPLATE="${CONTRACTS_DIR}/${CONTRACT}.wit"
INFO_FILE="${ARTIFACTS_DIR}/${CONTRACT}.info.json"

if [[ -z "$UTXO" && -f "${ARTIFACTS_DIR}/${CONTRACT}.utxo" ]]; then
    UTXO=$(cat "${ARTIFACTS_DIR}/${CONTRACT}.utxo")
fi
[[ -n "$UTXO" ]] || { echo "Set UTXO=txid:vout or run ./scripts/fund.sh first" >&2; exit 1; }

TXID="${UTXO%%:*}"
VOUT="${UTXO##*:}"
DEST=$(get_unconfidential "${DESTINATION_ADDRESS:-tlq1qq2g07nju42l0nlx0erqa3wsel2l8prnq96rlnhml262mcj7pe8w6ndvvyg237japt83z24m8gu4v3yfhaqvrqxydadc9scsmw}")
SEND_BTC=$(awk -v sats="${SEND_SATS:-99900}" 'BEGIN { printf "0.%08d", sats }')
FEE_BTC=$(awk -v sats="${FEE_SATS:-100}" 'BEGIN { printf "0.%08d", sats }')

CMR=$(jq -r .cmr "$INFO_FILE")
wait_for_tx "$TXID"
fetch_vout "$TXID" "$VOUT" "${TMPDIR}/funding-vout.json"
HEX=$(jq -r .scriptpubkey "${TMPDIR}/funding-vout.json")
ASSET=$(jq -r .asset "${TMPDIR}/funding-vout.json")
VALUE=$(jq -r .value "${TMPDIR}/funding-vout.json")
VALUE_BTC=$(sats_to_btc "$VALUE")

echo "==> ATTACK DEMO: signing with Bob's key (unauthorized)"
PSET=$("$HAL" simplicity pset create \
    "[ { \"txid\": \"${TXID}\", \"vout\": ${VOUT} } ]" \
    "[ { \"${DEST}\": ${SEND_BTC} }, { \"fee\": ${FEE_BTC} } ]" | jq -r .pset)
PSET=$("$HAL" simplicity pset update-input "$PSET" "$VOUT" \
    -i "${HEX}:${ASSET}:${VALUE_BTC}" -c "$CMR" -p "$INTERNAL_KEY" | jq -r .pset)

BAD_SIG=$("$HAL" simplicity sighash "$PSET" "$VOUT" "$CMR" -x "$PRIVKEY_BOB" | jq -r .signature)
echo "Wrong signature: ${BAD_SIG}"

cp "$WITNESS_TEMPLATE" "${TMPDIR}/witness.wit"
if [[ "$(uname)" == "Darwin" ]]; then
    sed -i '' "s/0x[0-9a-f]*/0x${BAD_SIG}/" "${TMPDIR}/witness.wit"
else
    sed -i "s/0x[0-9a-f]*/0x${BAD_SIG}/" "${TMPDIR}/witness.wit"
fi

if [[ -f "$ARGS_FILE" ]]; then
    COMPILED_JSON=$("$SIMC" --json "$PROGRAM_SOURCE" -a "$ARGS_FILE" -w "${TMPDIR}/witness.wit")
else
    COMPILED_JSON=$(compile_with_witness "$PROGRAM_SOURCE" "${TMPDIR}/witness.wit")
fi
PROGRAM=$(echo "$COMPILED_JSON" | jq -r .program)
WITNESS=$(echo "$COMPILED_JSON" | jq -r .witness)

echo "==> Attempting finalize (expect failure)..."
set +e
FINALIZE_OUT=$("$HAL" simplicity pset finalize "$PSET" "$VOUT" "$PROGRAM" "$WITNESS" 2>&1)
FINALIZE_RC=$?
set -e

if [[ $FINALIZE_RC -ne 0 ]]; then
    echo "SUCCESS: Contract rejected invalid witness at finalize time."
    echo "$FINALIZE_OUT"
    exit 0
fi

echo "Finalize succeeded unexpectedly; trying broadcast..."
RAW_TX=$(echo "$FINALIZE_OUT" | jq -r .pset | xargs -I{} "$HAL" simplicity pset extract {} | jq -r)
set +e
BROADCAST_OUT=$(broadcast_tx "$RAW_TX" 2>&1)
BROADCAST_RC=$?
set -e

if [[ $BROADCAST_RC -ne 0 ]] || echo "$BROADCAST_OUT" | grep -qiE 'reject|invalid|error'; then
    echo "SUCCESS: Network rejected the invalid spend."
    echo "$BROADCAST_OUT"
else
    echo "UNEXPECTED: Transaction may have been accepted: $BROADCAST_OUT" >&2
    exit 1
fi
