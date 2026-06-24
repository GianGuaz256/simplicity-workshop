#!/usr/bin/env bash
# Shared helpers for the standalone lesson track.
set -euo pipefail

LESSON_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONTRACTS_DIR="${LESSON_ROOT}/contracts"
ARTIFACTS_DIR="${LESSON_ROOT}/artifacts"

# Prefer workshop-built tools when present.
SIMC="${SIMC:-$(command -v simc-workshop 2>/dev/null || command -v simc)}"
HAL="${HAL:-$(command -v hal-simplicity-workshop 2>/dev/null || command -v hal-simplicity)}"

# Liquid testnet APIs (primary + fallbacks for propagation delays)
ESPLORA_API="${ESPLORA_API:-https://blockstream.info/liquidtestnet/api}"
ESPLORA_FALLBACK="${ESPLORA_FALLBACK:-https://liquid.network/liquidtestnet/api}"
FAUCET_URL="${FAUCET_URL:-https://liquidtestnet.com/faucet}"

# BIP-341 NUMS internal key (Taproot key-path disabled)
INTERNAL_KEY="${INTERNAL_KEY:-50929b74c1a04954b78b4b6035e97a5e078a5a0f28ec96d547bfee9ace803ac0}"

# Well-known secp256k1 test private key (1 * G), testnet only
PRIVKEY_ALICE="${PRIVKEY_ALICE:-0000000000000000000000000000000000000000000000000000000000000001}"

load_env() {
    if [[ -f "${LESSON_ROOT}/.env" ]]; then
        # shellcheck disable=SC1091
        source "${LESSON_ROOT}/.env"
    elif [[ -f "${LESSON_ROOT}/.env.example" ]]; then
        # shellcheck disable=SC1091
        source "${LESSON_ROOT}/.env.example"
    fi
}

require_tools() {
    local missing=()
    for tool in "$SIMC" "$HAL" jq curl; do
        command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
    done
    if ((${#missing[@]})); then
        echo "Missing required tools: ${missing[*]}" >&2
        echo "Run: bash setup.sh" >&2
        exit 1
    fi
    if ! "$HAL" simplicity pset --help >/dev/null 2>&1; then
        echo "hal-simplicity is too old (needs pset subcommands). Run: bash setup.sh" >&2
        exit 1
    fi
}

# Extract base64 program from simc output (supports --json and legacy text format).
compile_program() {
    local source="$1"
    shift
    if "$SIMC" --help 2>&1 | grep -q '\-\-json'; then
        "$SIMC" --json "$source" "$@" | jq -r .program
    else
        "$SIMC" "$source" "$@" | awk '/^Program:/{getline; print; exit}'
    fi
}

compile_with_witness() {
    local source="$1"
    local witness="$2"
    if "$SIMC" --help 2>&1 | grep -q '\-\-json'; then
        "$SIMC" --json "$source" -w "$witness"
    else
        local program witness_hex
        program=$(compile_program "$source" -w "$witness")
        witness_hex=$("$HAL" simplicity info "$program" 2>/dev/null | jq -r '.witness // empty')
        jq -n --arg program "$program" --arg witness "$witness_hex" '{program: $program, witness: $witness}'
    fi
}

program_info() {
    local program="$1"
    shift
    "$HAL" simplicity info "$@" "$program" | jq
}

get_unconfidential() {
    local addr="$1"
    if "$HAL" address inspect "$addr" | jq -e 'has("unconfidential")' >/dev/null 2>&1; then
        "$HAL" address inspect "$addr" | jq -r .unconfidential
    else
        echo "$addr"
    fi
}

sats_to_btc() {
    awk -v sats="$1" 'BEGIN { printf "0.%08d", sats }'
}

# Fetch tx JSON from Esplora; tries primary API then fallbacks, with retries.
fetch_tx_json() {
    local txid="$1"
    local attempt base resp
    for attempt in $(seq 1 5); do
        for base in "${ESPLORA_API}/tx/" "${ESPLORA_FALLBACK}/tx/"; do
            resp=$(curl -sfSL --connect-timeout 5 --max-time 15 "${base}${txid}" 2>/dev/null) || continue
            if echo "$resp" | jq -e '.txid and (.vout | length > 0)' >/dev/null 2>&1; then
                echo "$resp"
                return 0
            fi
        done
        [[ "$attempt" -lt 5 ]] && sleep 2
    done
    return 1
}

wait_for_tx() {
    local txid="$1"
    echo -n "Waiting for tx ${txid}..."
    for _ in $(seq 1 90); do
        if fetch_tx_json "$txid" >/dev/null 2>&1; then
            echo " found."
            return 0
        fi
        echo -n "."
        sleep 2
    done
    echo " timeout." >&2
    return 1
}

# Call after wait_for_tx; retries because Esplora can be briefly flaky right after indexing.
fetch_vout() {
    local txid="$1"
    local vout="$2"
    local outfile="$3"
    local tx_json attempt
    for attempt in $(seq 1 10); do
        if tx_json=$(fetch_tx_json "$txid" 2>/dev/null); then
            echo "$tx_json" | jq ".vout[${vout}]" > "$outfile"
            if jq -e '.scriptpubkey and (.value != null) and (.asset != null)' "$outfile" >/dev/null; then
                return 0
            fi
        fi
        [[ "$attempt" -lt 10 ]] && sleep 2
    done
    echo "Could not fetch tx ${txid} from Esplora (tx may still be propagating)." >&2
    echo "Check: https://blockstream.info/liquidtestnet/tx/${txid}" >&2
    echo "Retry: UTXO=${txid}:${vout} ./scripts/spend.sh p2pk --broadcast" >&2
    return 1
}

fund_from_faucet() {
    local address="$1"
    curl -sSL "${FAUCET_URL}?address=${address}&action=lbtc" \
        | sed -n 's/.*with transaction \([0-9a-f]*\)\..*$/\1/p'
}

broadcast_tx() {
    local raw_tx="$1"
    curl -sX POST "${ESPLORA_API}/tx" -d "$raw_tx"
}
