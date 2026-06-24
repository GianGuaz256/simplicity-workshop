#!/usr/bin/env bash
# Fund a contract address on Liquid testnet via the public faucet.
# Usage: ./scripts/fund.sh [contract]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
load_env
require_tools

CONTRACT="${1:-p2pk}"
INFO_FILE="${ARTIFACTS_DIR}/${CONTRACT}.info.json"

if [[ ! -f "$INFO_FILE" ]]; then
    echo "Run ./scripts/compile.sh ${CONTRACT} first" >&2
    exit 1
fi

ADDRESS=$(jq -r .liquid_testnet_address_unconf "$INFO_FILE")
echo "==> Requesting tLBTC from faucet for ${ADDRESS}"
TXID=$(fund_from_faucet "$ADDRESS")

if [[ -z "$TXID" ]]; then
    echo "Faucet did not return a transaction id. Try again or use a pre-funded UTXO." >&2
    exit 1
fi

echo "Faucet txid: ${TXID}"
echo "${TXID}" > "${ARTIFACTS_DIR}/${CONTRACT}.funding.txid"
echo "UTXO: ${TXID}:0"
echo "${TXID}:0" > "${ARTIFACTS_DIR}/${CONTRACT}.utxo"

wait_for_tx "$TXID" || true
echo "Explorer: https://blockstream.info/liquidtestnet/tx/${TXID}"
echo "Waiting a few seconds for Esplora to index the full transaction..."
sleep 5
