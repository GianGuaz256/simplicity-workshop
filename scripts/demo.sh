#!/usr/bin/env bash
# End-to-end P2PK demo on Liquid testnet.
# Usage: ./scripts/demo.sh [--broadcast] [destination-address]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BROADCAST=0
DEST=""
for arg in "$@"; do
    case "$arg" in
        --broadcast) BROADCAST=1 ;;
        *) DEST="$arg" ;;
    esac
done

[[ -n "$DEST" ]] && export DESTINATION_ADDRESS="$DEST"
export BROADCAST

bash "${SCRIPT_DIR}/compile.sh" p2pk
bash "${SCRIPT_DIR}/fund.sh" p2pk
bash "${SCRIPT_DIR}/spend.sh" p2pk $([[ "$BROADCAST" == "1" ]] && echo --broadcast)

echo
echo "Demo complete. To run the attack demo, fund again then run:"
echo "  ./scripts/attack.sh p2pk"
