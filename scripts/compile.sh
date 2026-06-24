#!/usr/bin/env bash
# Compile a contract and derive Liquid testnet address + CMR.
# Usage: ./scripts/compile.sh [contract]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"
load_env
require_tools

CONTRACT="${1:-p2pk}"
PROGRAM_SOURCE="${CONTRACTS_DIR}/${CONTRACT}.simf"
ARGS_FILE="${CONTRACTS_DIR}/${CONTRACT}.args"

if [[ ! -f "$PROGRAM_SOURCE" ]]; then
    echo "Unknown contract: $CONTRACT" >&2
    exit 1
fi

echo "==> Compiling ${CONTRACT}.simf"
if [[ -f "$ARGS_FILE" ]]; then
    COMPILED=$("$SIMC" --json "$PROGRAM_SOURCE" -a "$ARGS_FILE" | jq -r .program)
else
    COMPILED=$(compile_program "$PROGRAM_SOURCE")
fi

mkdir -p "$ARTIFACTS_DIR"
echo "$COMPILED" > "${ARTIFACTS_DIR}/${CONTRACT}.program.b64"

echo
echo "==> Program info (CMR, address, decode tree)"
program_info "$COMPILED" | tee "${ARTIFACTS_DIR}/${CONTRACT}.info.json"

CMR=$(jq -r .cmr "${ARTIFACTS_DIR}/${CONTRACT}.info.json")
ADDRESS=$(jq -r .liquid_testnet_address_unconf "${ARTIFACTS_DIR}/${CONTRACT}.info.json")

echo
echo "Contract: ${CONTRACT}"
echo "CMR:      ${CMR}"
echo "Address:  ${ADDRESS}"
echo
echo "Artifacts saved to artifacts/${CONTRACT}.*"
