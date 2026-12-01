# Vault Saver — Set It and Forget It

**Reactive Omni Buildathon (DoraHacks) · Track: "Set It and Forget It" · Reactive Lasna testnet**

Vault Saver is automatic saving with zero keepers and zero servers. You deposit
testnet lREACT into a vault **once**, pick a fixed amount and a savings address,
and then you forget it exists: every ~100 blocks a Reactive contract wakes up
on its own, calls the vault back through the Reactive Network, and the vault
moves your fixed amount into your savings address. No cron server, no bot, no
one has to remember to press anything — the automation lives entirely on-chain.

## Why this concept (decision record)

The track asks for beginner-friendly personal automation. Candidates:

| Concept | Verdict |
|---|---|
| **Vault Saver (periodic auto-save)** | ✅ **Chosen.** It is the canonical "set it and forget it" behaviour (like an automatic transfer to a savings account), needs only the protocol's own CRON events as the trigger, and the whole loop — origin event → reaction → callback → value moved — can live on Lasna alone, so it is cheap to run and easy to prove on the explorer. |
| Recurring payment to a third party | Same machinery, weaker story: a "payment" that pays your own second address demonstrates nothing extra, while saving is a behaviour every judge already does with their bank account. |
| Price/condition-triggered action (e.g. react to a Transfer) | Needs a live origin contract emitting the right events and produces an irregular, hard-to-film loop. CRON gives a predictable tick every ~2 minutes — far better for a <3 min demo video and for collecting several loop tx hashes. |

Trigger choice: **Cron100** (~100 blocks ≈ 2 min) so a full loop is visible
within minutes during judging/demo. Production would use Cron10000 (~3 h) or a
daily schedule — a one-line change, noted in the contract.

## The loop

```
        Lasna testnet (chain 5318007) — everything happens here
 ┌────────────────────────────────────────────────────────────────┐
 │ Legacy system contract 0x000…fffFfF                            │
 │   emits Cron100 every ~100 blocks            (ORIGIN EVENT)    │
 │                │                                               │
 │                ▼  subscription (SYSTEM.subscribe)              │
 │ AutoSaverReactive  (AbstractReactive)                          │
 │   react() → SYSTEM.requestCallbackV_1_0(...) (CALLBACK REQUEST)│
 │                │                                               │
 │                ▼  delivered by callback proxy = system contract│
 │                │  0x8888…8888, first payload arg overwritten    │
 │                │  with the reactive contract's address         │
 │ AutoSaverVault  (AbstractCallback)                             │
 │   sweep() → moves amountPerSave → savings address  (ACTION)    │
 │   emits Saved / SkippedLowBalance                              │
 └────────────────────────────────────────────────────────────────┘
```

Authentication is the documented double guard: the vault only accepts `sweep()`
from the callback proxy (`onlyServiceProvider`) and only when the injected
sender is our reactive contract (`onlyCallbackSender`). A low balance never
reverts (a failed callback is still billed) — it emits `SkippedLowBalance`.

## Contracts

| File | Role |
|---|---|
| `contracts/AutoSaverReactive.sol` | Subscribes to Cron100 on Lasna; on each tick requests a callback to the vault. Owner can `setRecipient`, `pause`/`resume`, `coverDebt`. |
| `contracts/AutoSaverVault.sol` | Holds the saver's deposits; `deposit()`, `configure()`, `withdrawAll()` for the saver; `sweep()` is the callback entry point that performs each save. |

Built on the official `reactive-lib-omni` library (`lib/reactive`, imported as
`@reactive/…`). Solidity 0.8.29, Foundry.

## Build

```bash
forge build        # Compiler run successful (Solc 0.8.29)
```

## Funding (needed before deploy)

Lasna's official faucet is a swap: send Sepolia ETH to a faucet contract and
receive lREACT at **1 ETH → 100 lREACT**.

```bash
# Ethereum Sepolia faucet contract (Base Sepolia: 0x2afaFD298b23b62760711756088F75B7409f5967)
cast send 0x9b9BB25f1A81078C544C829c5EB7822d747Cf434 \
  --rpc-url $SEPOLIA_RPC --private-key $DEV_KEY \
  "request(address)" $DEV_ADDRESS --value 0.05ether   # -> 5 lREACT on Lasna
```

~5 lREACT comfortably covers deployment + funding both contracts + a demo
deposit. See `RESEARCH.md` for the full network/faucet notes.

## Deploy

```bash
bash scripts/deploy.sh
```

Deploys the reactive contract (funded), then the vault (funded, wired to the
reactive contract), points the reactive contract at the vault, and makes the
first deposit. Addresses and every loop tx hash get recorded in
`DEPLOYMENT.md`. After capturing demo evidence, run `pause()` on the reactive
contract so Cron ticks stop billing it.

## Submission checklist (Reactive Omni Buildathon, deadline 6 Dec 2026 03:00 WIB)

- [x] Contracts written + compile locally (`forge build` ✅)
- [x] Dev wallet (testnet-only) created, stored locally chmod 600
- [ ] Fund dev wallet with lREACT (needs one user-side faucet claim — see DEPLOYMENT.md)
- [ ] Deploy via `scripts/deploy.sh`; record addresses + tx hashes in `DEPLOYMENT.md`
- [ ] Capture ≥2 full loops on the explorer (Cron tx → reactive tx → callback tx → `Saved`)
- [ ] Publish this repo publicly (open-source, MIT) on GitHub
- [ ] Demo video < 3 min: deposit once → wait one tick → savings balance grows → show the three tx hashes on lasna-omni.reactscan.net → pause
- [ ] Submit on DoraHacks with repo link, video, contract addresses, tx hashes

## Safety notes

- Everything is **testnet only**; lREACT has no value. The dev wallet in
  `.dev-wallet` was generated fresh for this project, is git-ignored, and is
  **not** the user's wallet — the user's own wallets were never touched.
- The saver's escape hatch is `withdrawAll()` — funds are never locked by the
  automation.
