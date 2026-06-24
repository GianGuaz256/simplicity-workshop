#!/usr/bin/env bash
# Build lesson-pinned simc and hal-simplicity from BlockstreamResearch repos.
set -euo pipefail

LESSON_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="${LESSON_ROOT}/.toolchain-src"
CARGO_BIN="${CARGO_HOME:-$HOME/.cargo}/bin"

mkdir -p "$SRC_DIR" "$CARGO_BIN"

clone_or_pull() {
    local name="$1" url="$2"
    if [[ -d "${SRC_DIR}/${name}/.git" ]]; then
        git -C "${SRC_DIR}/${name}" pull --ff-only || true
    else
        git clone --depth 1 "$url" "${SRC_DIR}/${name}"
    fi
}

echo "==> Building SimplicityHL (simc with --json)"
clone_or_pull SimplicityHL https://github.com/BlockstreamResearch/SimplicityHL.git
cargo build --release --bin simc --features serde --manifest-path "${SRC_DIR}/SimplicityHL/Cargo.toml"
SIMC_BIN=$(cargo metadata --format-version 1 --manifest-path "${SRC_DIR}/SimplicityHL/Cargo.toml" | jq -r '.target_directory')/release/simc
cp "$SIMC_BIN" "${CARGO_BIN}/simc-workshop"
echo "Installed ${CARGO_BIN}/simc-workshop"

echo "==> Building hal-simplicity (with pset support)"
clone_or_pull hal-simplicity https://github.com/BlockstreamResearch/hal-simplicity.git
cargo build --release --manifest-path "${SRC_DIR}/hal-simplicity/Cargo.toml"
HAL_BIN=$(cargo metadata --format-version 1 --manifest-path "${SRC_DIR}/hal-simplicity/Cargo.toml" | jq -r '.target_directory')/release/hal-simplicity
cp "$HAL_BIN" "${CARGO_BIN}/hal-simplicity-workshop"
echo "Installed ${CARGO_BIN}/hal-simplicity-workshop"

echo
echo "Toolchain ready. Verify with: bash preflight.sh"
