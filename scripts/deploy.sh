#!/usr/bin/env bash
# Vault Saver — end-to-end deploy to Reactive Lasna testnet.
#
# Prereqs:
#   1. Foundry installed (forge/cast on PATH).
#   2. Dev wallet funded with lREACT on Lasna (see README "Funding" — swap
#      Sepolia ETH via the official Reactive faucet contracts first).
#   3. .dev-wallet file present in the project root (chmod 600).
#
# Usage:  bash scripts/deploy.sh
# Optional env: SAVINGS_ADDRESS (default: the deployer address itself),
#               RC_FUND (default 1.0 lREACT), VAULT_FUND (default 0.5),
#               DEPOSIT (default 0.3).
set -euo pipefail
cd "$(dirname "$0")/.."

RPC="https://lasna-omni-rpc.rnk.dev"
SYSTEM_PROXY="0x8888888888888888888888888888888888888888"

PK="$(grep -i 'private key' .dev-wallet | awk '{print $NF}')"
DEPLOYER="$(grep -i 'address' .dev-wallet | awk '{print $NF}')"
SAVINGS_ADDRESS="${SAVINGS_ADDRESS:-$DEPLOYER}"
RC_FUND="${RC_FUND:-1.0}"
VAULT_FUND="${VAULT_FUND:-0.5}"
DEPOSIT="${DEPOSIT:-0.3}"
AMOUNT_PER_SAVE="${AMOUNT_PER_SAVE:-0.05}"

echo "Deployer: $DEPLOYER"
echo "Lasna balance: $(cast balance "$DEPLOYER" --rpc-url "$RPC") wei"

echo "== 1/4 Deploy AutoSaverReactive (funded with $RC_FUND lREACT) =="
RC_ADDR="$(forge create contracts/AutoSaverReactive.sol:AutoSaverReactive \
  --rpc-url "$RPC" --private-key "$PK" --value "${RC_FUND}ether" --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["contract_address"])')"
echo "AutoSaverReactive: $RC_ADDR"

echo "== 2/4 Deploy AutoSaverVault (funded with $VAULT_FUND lREACT) =="
VAULT_ADDR="$(forge create contracts/AutoSaverVault.sol:AutoSaverVault \
  --rpc-url "$RPC" --private-key "$PK" --value "${VAULT_FUND}ether" --json \
  --constructor-args "$SYSTEM_PROXY" "$RC_ADDR" "$SAVINGS_ADDRESS" "$(cast to-wei "$AMOUNT_PER_SAVE" ether)" \
  | python3 -c 'import json,sys; print(json.load(sys.stdin)["contract_address"])')"
echo "AutoSaverVault: $VAULT_ADDR"

echo "== 3/4 Point the reactive contract at the vault =="
cast send "$RC_ADDR" "setRecipient(address)" "$VAULT_ADDR" --rpc-url "$RPC" --private-key "$PK"

echo "== 4/4 Deposit $DEPOSIT lREACT into the vault (this is what gets saved from) =="
cast send "$VAULT_ADDR" "deposit()" --value "${DEPOSIT}ether" --rpc-url "$RPC" --private-key "$PK"

cat <<EOF

Deployed. The loop is now live:
  Cron100 tick (legacy system contract, Lasna) -> AutoSaverReactive.react()
  -> CallbackRequest -> callback proxy (system contract) -> AutoSaverVault.sweep()
  -> $AMOUNT_PER_SAVE lREACT moves to $SAVINGS_ADDRESS, roughly every ~100 blocks (~2 min).

Wait ~3-5 minutes, then verify:
  cast call $VAULT_ADDR "savesExecuted()(uint256)" --rpc-url $RPC
  cast call $VAULT_ADDR "totalSaved()(uint256)" --rpc-url $RPC
  Explorer: https://lasna-omni.reactscan.net/address/$VAULT_ADDR

Record all addresses + tx hashes in DEPLOYMENT.md, then PAUSE to stop billing:
  cast send $RC_ADDR "pause()" --rpc-url $RPC --private-key <key>
EOF
