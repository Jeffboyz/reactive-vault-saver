# Deployment — Vault Saver (Reactive Lasna testnet)

Status: **DEPLOYED; loop origin→reactive LIVE; callback delivery STILL
STALLED network-side** (re-checked 30 Nov 2026, eighth session — see
"Re-check session 8" below). Contracts are deployed and the reactive half of
the loop has now fired 122 times total; the Reactive Signer/validators have
still not delivered a single callback to the vault, so the contract was
**paused again** to stop billing while the delivery side is pending.
`resume()` re-activates in one tx. **RESERVE: deployer effectively EMPTY at
~0.0053 lREACT after the final 0.2 top-up this session — NO further top-up
is possible from existing funds; any future resume window needs fresh
lREACT first (Sepolia faucet claim → swap via official Reactive faucet)
or must run on whatever reserves remain in the system-contract ledger.**

## Dev wallet (testnet-only, generated for this project)

- Address: `0x738455E96D0684E318ebDF22BdbA2d56d77a32a3`
- Key file: `.dev-wallet` in this folder (chmod 600, git-ignored). Not the
  user's wallet; never funded with anything of value.

## Funding (done 25 Nov 2026)

- User claimed 0.05 Sepolia ETH (Google Cloud faucet) → dev wallet.
  Claim tx: `0xe94dc4fba34663351f3a04aeef1091f9a63e4cdb8af4225bdd70176bcee5d34e`
  (Ethereum Sepolia). Balance verified on-chain: exactly 0.05 ETH.
- Swap via official Reactive faucet (Ethereum Sepolia
  `0x9b9BB25f1A81078C544C829c5EB7822d747Cf434`, `request(address)`, 0.04 ETH,
  kept ~0.01 ETH back):
  tx `0xb6187e676b9d43daad36270d847cb4dcf2a408b38659465d7da8cecc2eb19036`
  → **4.2 lREACT** received on Lasna.
- RPC notes: from the build VM, `lasna-omni-rpc.rnk.dev` returns empty
  replies; the official docs' Lasna RPC `https://lasna-rpc.rnk.dev`
  (chainId 5318007) works and was used for everything below. Sepolia via
  `https://sepolia.gateway.tenderly.co` (publicnode is Cloudflare-blocked
  from the VM). Lasna txs need a real priority fee: forge's default
  (priority 1 wei) stuck in the mempool; `--gas-price 400gwei
  --priority-gas-price 200gwei` confirmed instantly (this matches the
  official Debugging page's nonce/gas guidance).

## Results

| Item | Value |
|---|---|
| Faucet swap tx (Sepolia) | `0xb6187e676b9d43daad36270d847cb4dcf2a408b38659465d7da8cecc2eb19036` |
| lREACT received | 4.2 |
| AutoSaverReactive | `0xa8FaEDbB94c91E5C0f174DE74c57e93416413D1F` |
| AutoSaverVault | `0x659A439C8A9F3a6aBd2Cd3d65cF49aE37cbB4F91` |
| Deploy tx (reactive) | `0x5517cf11e6da55e9da5960bfdf1618ab2a43e32e2a85f0d3fa5af6c924a4c9df` (funded 1.0 lREACT) |
| Deploy tx (vault) | `0x91b1c4f345a93a7642d7edb2686b7caf59fed8edc38ceea0ee2623151cc3de35` (funded 0.5 lREACT) |
| setRecipient tx | `0xb9b2874ec8022196590b043717e507af6f98f4b00691fa2a7c58328de0021ef0` |
| deposit tx (0.3 lREACT) | `0x631e86b393f8b76b07ea1adfe0c3289b8f88d061ce6a2bffac17cb86fad2919a` |
| depositTo reserves tx (vault / reactive) | `0xe6726469667c9ff143d34924dee932e28608b5610a42199accca69ac64cca35b` / `0xd4f70ccb01605f12a2730dade0ae6fc0e49daba1931321ae7de157a83512dbbc` (0.2 lREACT each) |
| Loop #1: Cron origin → reactive tx | block 9159601, reactive tx `0x6b8a3ebc2c9e73e44c9de7b4878036c7c89f6b59b893e8490acea6940272fa34` — callback **requested, not delivered** |
| Loop #2: Cron origin → reactive tx | block 9159701, reactive tx `0x481a672680a831883492e9f3f58892a9cce264387b232e2c7a2acc3cd10ecad7` — callback **requested, not delivered** |
| Further reactive txs (all Cron100, every 100 blocks) | blocks 9159801 `0x0e4bd5c0…9430bcb`, 9159901 `0x6252a852…2d296b41`, 9160001 `0x3e92d9aa…5c7382`, 9160101 `0xb39e153a…613b3864`, 9160201 `0xaef9fe80…a125b883`, 9160301 `0x82bd4ef4…3baa45b5`, 9160401 `0x6862174e…8fd35f`, 9160501 `0x0d2527db…03d764b38`, 9160601 `0xe0347468…04992429` (full hashes in chain logs of the reactive contract) |
| Callback txs (destination) | **none yet** — `savesExecuted = 0`, `totalSaved = 0` |
| Savings address balance after loops | unchanged (no sweep executed yet) |
| Paused at (tx) | first session: `0x25fe00007ee87a3078745c067ddf39a8ed0a8bda6d6dd9d3bc8e70cc745efe09`; re-paused after re-check: `0x9227f125e1f9ce5124022f0db3f4294a3e1d9638d4c3bb4dc006d311db89a3f5` (`active=false`, unsubscribed) |

Final balances after first session (lREACT): deployer ≈ 1.2327 · reactive
contract ≈ 0.9266 (+0.1161 reserves) · vault 0.8 (+0.2 reserves). Sepolia
leftover ≈ 0.01 ETH. Post-re-check balances are in the "Re-check session"
section below.

## Blocker: callback delivery stalled on Lasna (network side)

Evidence the request leg is fully correct:

- 11 Cron100 ticks → 11 `react()` executions → 11 `requestCallbackV_1_0`
  calls; the system contract emitted its `Callback` event in every reactive
  tx (checked in receipts), `callbacksRequested = 11`, reactive contract
  billed normally (balance 1.0 → 0.9266), `debt = 0` for both contracts.
- `getCallbacks(reactiveTxHash)` on the system contract returns `[]` for the
  first, middle and latest reactive txs. Per the official Debugging page,
  validators write these records after delivery, so an empty array means
  **not delivered yet**, not failed.
- Every documented local cause was ruled out / fixed during the run:
  callback gas limit 1,000,000 (≥ 100,000 minimum); recipient has code;
  recipient debt = 0; callback proxy = system contract `0x8888…8888`
  (matches the official Origins & Destinations table for Lasna, chainId
  5318007, which also lists Lasna as a valid destination); payload reserves
  the first address slot per docs; reserves topped up via `depositTo()`
  (0.2 lREACT each contract) — new callbacks requested after the top-up
  still were not delivered within the monitoring window (~1 hour total).

Conclusion: delivery is pending on the Reactive Signer/validator side of
the Lasna testnet; nothing in the contracts or funding blocks it.

## Re-check session (25 Nov 2026, ~02:30–02:53 WIB / 19:30–19:53 UTC)

Purpose: verify whether the stalled callbacks had been delivered in the
meantime, and if not, resume briefly to give the network fresh ticks.

1. **Pre-resume check:** `savesExecuted = 0`, `totalSaved = 0`,
   `callbacksRequested = 11`, `active = false` (block 9160773) — the 11 old
   callbacks were still **not delivered**. Note: this session,
   `getCallbacks(bytes32)` on the system contract **reverted** (empty data)
   via `https://lasna-rpc.rnk.dev` for old and new reactive tx hashes alike
   (the omni RPC endpoint did not answer from the VM), so delivery status
   was judged by `savesExecuted`/`totalSaved` on the vault, which is the
   ground truth for an executed sweep.
2. **Resume:** tx
   `0x08b216876d02db4a9c0c56d1152f9d070ce0dff94c7bdcf410443a6c633a75ce`
   (block 9160810, success, re-subscribed to Cron100; `active = true`).
3. **Monitoring (~21 min, blocks 9160818 → 9162011):** 12 fresh Cron100
   ticks fired — ticks 12–23, `callbacksRequested` 11 → 23 — each with the
   system contract's callback-request event in the receipt (verified on
   tick 12). New reactive txs:
   - 9160901 `0xaca047e09a50dee1eb982dfc239f3386cbb8ae6ff3a5ac62a28c9cfa4b3a67e7`
   - 9161001 `0x86a3cac10fad8f4e370d8c346133024257250738c2c7e128716680d3e87e5942`
   - 9161101 `0x7ee7d7762890474efa647477c9835fd880b89eabca67be4016950a524e7b9745`
   - 9161201 `0x5cb6aaa2e73435727a7d507dd2385ec48afd514265c6f5b2a5a53709e2c905b3`
   - 9161301 `0x5f26a9d61daf4359ca87ffe356c1edd55c81d2b82ca336011fac0d2b190f5e6c`
   - 9161401 `0x59c3af52be80eb02929638a7ab516c40d3911305f70fd951ef885c3f09b893ec`
   - 9161501 `0x8106fce87052ac94baa7cd920446bd31bd3080a542beeac66a6c046ce624eba9`
   - 9161601 `0x3bd2a8ccf1e999fbfce6b43123be5813ca39dc7f89221a247378c65888719da0`
   - 9161701 `0xec772f5eb07f955cd165b8bbc4e4e9705c34386cbd487647e7a6d848701aa9bf`
   - 9161801 `0xdd663bc28df103ec3fb9e206d000691730d6eb59d8bdc7ac874935418d9b0196`
   - 9161901 `0x855ba337d697dcb0e0cb5a1fd256f6721178b241ed7019fdd82300e278165055`
   - 9162001 `0x6d992e315542c30bc291dc3f884b0bb1f86749641950b7c1dc1c1f0a5043586a`
4. **Result: still zero deliveries.** `savesExecuted = 0`, `totalSaved = 0`
   at the end of the window; savings address balance unchanged. The stall is
   unchanged from the first session — request leg healthy, delivery leg
   (Reactive Signer/validators on Lasna) still not executing callbacks.
5. **Paused again:** tx
   `0x9227f125e1f9ce5124022f0db3f4294a3e1d9638d4c3bb4dc006d311db89a3f5`
   (block 9162031, success; `active = false` verified).
   Final balances (lREACT): deployer ≈ 1.2056 · reactive contract ≈ 0.8748
   · vault 0.8. Sepolia leftover ≈ 0.01 ETH (unchanged).

## Next steps when delivery recovers

1. `cast send $RC "resume()"` (settles debt, re-subscribes to Cron100).
2. Watch `savesExecuted()` on the vault; each delivered callback moves
   0.05 lREACT vault → savings address and emits `Saved`. Two delivered
   callbacks = the full-loop evidence the submission needs (origin Cron tx
   → reactive tx hashes above → callback tx hashes from `getCallbacks()`).
3. `pause()` again, publish the repo, record the demo video, submit on
   DoraHacks (deadline 6 Dec 2026 03:00 WIB).

## Re-check session 3 (25 Nov 2026, ~10:06–10:38 WIB, cron job cek-callback-reactive-harian)

1. **Pre-resume check (block 9186014):** `savesExecuted = 0`,
   `totalSaved = 0`, `callbacksRequested = 23`, `active = false` — the 23
   old callbacks still not delivered.
2. **Resume:** tx
   `0x42f43b4a2c7a5abf89b25396cf197d78d45a4f808be98a0e7f8c4f11bd357842`
   (block 9186060, success; `active = true`). Note: `.dev-wallet` holds
   address + private key separated by a space — pass the second field to
   `cast` (raw `cat` fails to decode).
3. **Monitoring (~28 min, blocks 9186088 → 9187609, 25 checks):** 16 fresh
   Cron100 ticks fired — `callbacksRequested` 23 → 39. Monitoring ran in
   two parts (part 1 cut short by a SIGTERM after check 8; part 2 ran
   checks 9–25 to completion). Full log:
   `~/workspace/goals/reactive-omni-buildathon/hidden_files/check-2026-11-25-1006.log`.
4. **Result: still zero deliveries.** `savesExecuted = 0`,
   `totalSaved = 0` at the end of the window. Cumulative totals now: 39
   ticks / 39 callback requests, 0 delivered.
5. **Paused again:** tx
   `0xc3ad4c351df1df5caeec085d578290874f5f096799064f3fa97bd9858dffbe2c`
   (block 9187682, success; `active = false` verified).
   Final balances (lREACT): reactive contract ≈ 0.6510 (16 ticks billed
   ~0.224 during this window) · vault 0.8 (unchanged). No user message sent
   (per schedule: silent while stalled before 4 Dec 2026).

## Re-check session 4 (26 Nov 2026, ~10:06–10:40 WIB, cron job cek-callback-reactive-harian)

1. **Pre-resume check (block 9265661):** `savesExecuted = 0`,
   `totalSaved = 0`, `callbacksRequested = 39`, `active = false` — the 39
   old callbacks still not delivered.
2. **Resume:** tx
   `0x4d156b13b9bc0c36f432c09c2d96323606f32428040105232c0c3576623c3901`
   (block 9265678, success; `active = true`).
3. **Monitoring (~28 min, blocks 9265690 → 9267226, 25 checks):** 16 fresh
   Cron100 ticks fired — `callbacksRequested` 39 → 55. Full log:
   `~/workspace/goals/reactive-omni-buildathon/hidden_files/check-2026-11-26-1006.log`.
4. **Result: still zero deliveries.** `savesExecuted = 0`,
   `totalSaved = 0` at the end of the window. Cumulative totals now: 55
   ticks / 55 callback requests (56 by the time of the pause check, one
   tick fired after the last monitor check), 0 delivered.
5. **Paused again:** tx
   `0xa695ca5f37270be255e5a79ddc5d0ab648d401f8023b5301db4129e8adbd010a`
   (block 9267335, success; `active = false` verified).
   Final balances (lREACT): reactive contract ≈ 0.4132 · vault 0.8
   (unchanged) · deployer ≈ 1.1514. No user message sent (per schedule:
   silent while stalled before 4 Dec 2026). Reactive balance is falling
   ~0.22 lREACT per ~16-tick resume window; at this burn rate roughly one
   more full-length resume window remains affordable before reserves run
   low — flag for the main session before the next resume.

## Re-check session 5 (27 Nov 2026, ~10:06–10:40 WIB, cron job cek-callback-reactive-harian)

1. **Pre-resume check (block 9345199):** `savesExecuted = 0`,
   `totalSaved = 0`, `callbacksRequested = 56`, `active = false` — the 56
   old callbacks still not delivered.
2. **Resume:** tx
   `0x8ad532edd56309adec7921adf16e0dbaf1e84741f9129b531a0cd1e15ce1a6ab`
   (block 9345222, success; `active = true`). Note: a duplicate `resume()`
   was sent in error right after (tx
   `0x5ff2d5f71d173145d2123ec2f562537429e4909a1024b47aea5f96a72a75b966`,
   block 9345234) — harmless (idempotent re-subscribe), only wasted a
   little gas; the resume tx hash to cite is the first one.
3. **Monitoring (~28 min, blocks 9345379 → 9346925, 25 checks):** 17 fresh
   Cron100 ticks fired — `callbacksRequested` 56 → 73 (74 by the time of
   the pause check). Full log:
   `~/workspace/goals/reactive-omni-buildathon/hidden_files/check-2026-11-27-1006.log`.
4. **Result: still zero deliveries.** `savesExecuted = 0`,
   `totalSaved = 0` at the end of the window. Cumulative totals now: 74
   ticks / 74 callback requests, 0 delivered.
5. **Paused again:** tx
   `0x7da3fdfb9170dcd09c73c7a04dc01d90a5e9877c855115fa7614cfe2be3d70d2`
   (block 9347058, success; `active = false` verified).
   Final balances (lREACT): reactive contract ≈ 0.1613 · vault 0.8
   (unchanged) · deployer ≈ 1.1165. No user message sent (per schedule:
   silent while stalled before 4 Dec 2026).
6. **RESERVE WARNING:** reactive contract burned ~0.25 lREACT this
   window (0.4132 → 0.1613) — faster than the ~0.22/16-tick rate of
   earlier sessions. Only ~11 ticks (~0.16 lREACT) remain in the reactive
   contract. The next daily check must either run a SHORT resume window
   (~10 min / ~6 ticks) or top up reserves first via `depositTo()`
   from the deployer (which still holds ~1.12 lREACT). Do NOT run another
   full 25-min window without topping up.

## Re-check session 6 (28 Nov 2026, ~10:06–10:40 WIB, cron job cek-callback-reactive-harian)

1. **Pre-resume check (block 9424929):** `savesExecuted = 0`,
   `totalSaved = 0`, `callbacksRequested = 74`, `active = false` — the 74
   old callbacks still not delivered.
2. **Top-up first (per session-5 warning):** `depositTo()` 0.4 lREACT to
   the reactive contract's system-contract reserves, tx
   `0x1069ce0b6d55b24de15bbce65ca4e6525feb50362f7f9e753f3ff212e16fd6cf`
   (block 9425024, success). Note: the top-up credits the system-contract
   reserve ledger, so `cast balance` of the reactive contract stays
   ~0.1613 — that native-balance reading does not reflect reserves.
   Deployer balance after top-up ≈ 0.72 lREACT.
3. **Resume:** tx
   `0x53eabd4448464b7b23cea162f09ad0211a478e63de465b9634cec87d2df86c7b`
   (block 9425085, success; `active = true`). Debts were 0 for both
   contracts before resume.
4. **Monitoring (~28 min, blocks 9425105 → 9426618, 25 checks):** 16 fresh
   Cron100 ticks fired — `callbacksRequested` 74 → 90. Monitoring ran in
   two parts: the first monitor process was killed by a runtime restart
   after check 6 (03:15:56 UTC); a continuation script ran checks 7–25
   to completion. Full log:
   `~/workspace/goals/reactive-omni-buildathon/hidden_files/check-2026-11-28-1006.log`.
5. **Result: still zero deliveries.** `savesExecuted = 0`,
   `totalSaved = 0` at the end of the window. Cumulative totals now: 90
   ticks / 90 callback requests, 0 delivered.
6. **Paused again:** tx
   `0xe121b8c87bb428bb1c16fb6a121496bef244117a43ef90f2bc7d5c5102a71e1f`
   (block 9426696, success; `active = false` verified).
   Final balances (lREACT): reactive contract native ≈ 0.1613 (unchanged
   — billing draws on the topped-up reserves) · vault 0.8 (unchanged) ·
   deployer ≈ 0.6739. No user message sent (per schedule: silent while
   stalled before 4 Dec 2026).
7. **RESERVE NOTE:** deployer is down to ~0.67 lREACT after the 0.4
   top-up; that still funds one more full top-up if needed. The 0.4
   top-up covered this window's 16 ticks — reserves are the binding
   constraint now, not the native balance. Next check: verify
   `callbacksRequested` keeps rising (proves reserves still cover
   billing) and top up again if ticks stop firing.

## Re-check session 7 (29 Nov 2026, ~10:06–10:40 WIB, cron job cek-callback-reactive-harian)

1. **Pre-resume check (block 9504603):** `savesExecuted = 0`,
   `totalSaved = 0`, `callbacksRequested = 90`, `active = false` — the 90
   old callbacks still not delivered.
2. **Top-up first (per session-6 note):** `depositTo()` 0.4 lREACT to
   the reactive contract's system-contract reserves, tx
   `0xfcc00342d49a62e6d1dbb575aad69a778ee56c93a0e1fec7694e4d9455be5fbe`
   (success). Deployer balance after top-up ≈ 0.2493 lREACT.
3. **Resume:** tx
   `0x758eeb9d64e02520ef4d5839388b1456a8bf427e4a384a00ad25578c4289b1ce`
   (success; `active = true` verified).
4. **Monitoring (~27 min, blocks 9504721 → 9506206, 25 checks):** 15 fresh
   Cron100 ticks fired — `callbacksRequested` 90 → 105. Full log:
   `~/workspace/goals/reactive-omni-buildathon/hidden_files/check-2026-11-29-1006.log`.
5. **Result: still zero deliveries.** `savesExecuted = 0`,
   `totalSaved = 0` at the end of the window. Cumulative totals now: 105
   ticks / 105 callback requests, 0 delivered.
6. **Paused again:** tx
   `0x5511d92f4534f885931b11cea56b2332760d5b4c608f2101bc44ae1f345606a5`
   (block 9506289, success; `active = false` verified).
   Final balances (lREACT): reactive contract native ≈ 0.1613 (unchanged
   — billing draws on the topped-up reserves) · vault 0.8 (unchanged) ·
   deployer ≈ 0.2363. No user message sent (per schedule: silent while
   stalled before 4 Dec 2026).
7. **RESERVE WARNING:** deployer is down to ~0.24 lREACT — only one more
   small top-up (~0.2) remains. At ~0.22 lREACT burned per full resume
   window, the next daily check (30 Nov) is likely the LAST full-length
   window affordable from existing funds. If callbacks are still stalled
   after that, either run SHORT windows (~10 min) or fund fresh lREACT
   via another Sepolia faucet swap before resuming. Flag for the main
   session: decide the funding/plan before the 30 Nov check.

## Re-check session 8 (30 Nov 2026, ~10:06–10:40 WIB, cron job cek-callback-reactive-harian)

1. **Pre-resume check (block 9584333):** `savesExecuted = 0`,
   `totalSaved = 0`, `callbacksRequested = 105`, `active = false` — the 105
   old callbacks still not delivered. Deployer 0.2363 lREACT; debts 0 for
   both contracts.
2. **Top-up first (last one affordable):** `depositTo()` 0.2 lREACT to the
   reactive contract's system-contract reserves, tx
   `0x07fdb8636f573394cead770668ee0bfa5e1cfa35e341fd5dae62880508259e42`
   (block 9584409, success). Deployer after top-up ≈ 0.0363 before gas.
3. **Resume:** tx
   `0x990784e14ef371f62e809ee69cab48c7925eb6a6f5c71c961e7a81e6d0a9a1d1`
   (block 9584418, success; `active = true` verified). Deployer after
   resume ≈ 0.0117 lREACT (resume gas at 400 gwei was expensive).
4. **Monitoring (~27 min, blocks 9584436 → 9585938, 25 checks):**
   15 fresh Cron100 ticks fired during the checks —
   `callbacksRequested` 105 → 120 (122 by the time of the pause check).
   Monitoring ran in two parts: the first monitor process was killed by a
   runtime restart after check 6 (03:14:30 UTC); a continuation script ran
   checks 7–25 to completion. Full log:
   `~/workspace/goals/reactive-omni-buildathon/hidden_files/check-2026-11-30-1006.log`.
5. **Result: still zero deliveries.** `savesExecuted = 0`,
   `totalSaved = 0` at the end of the window. Cumulative totals now: 122
   ticks / 122 callback requests, 0 delivered.
6. **Paused again — with a funding snag:** the first `pause()` attempt
   failed at gas estimation, and the retry with `--gas-limit 200000` at
   400 gwei failed with "insufficient funds" — deployer (0.0117 lREACT)
   could not afford 400 gwei gas. Base fee on Lasna is a flat 100 gwei,
   so `pause()` finally succeeded at `--gas-price 150gwei
   --priority-gas-price 50gwei --gas-limit 60000` (~43k gas used, ~0.0065
   lREACT), tx
   `0x7f311388dac0a00c801be0b8214573bf08a0a20fb957799b257be003c20b29fa`
   (block 9586109, success; `active = false` verified). **Lesson: at
   400 gwei a plain pause costs ~0.017 lREACT; with the deployer nearly
   empty, use ~150/50 gwei for future txs (base fee is 100 gwei).**
   Final balances (lREACT): reactive contract native ≈ 0.1613 (unchanged
   — billing draws on the topped-up reserves) · vault 0.8 (unchanged) ·
   deployer ≈ 0.0053. No user message sent (per schedule: silent while
   stalled before 4 Dec 2026).
7. **RESERVE EXHAUSTED:** deployer ≈ 0.0053 lREACT — not enough for even
   one more 400 gwei tx, and barely one cheap (~150 gwei) tx. The next
   daily check (1 Dec) CANNOT top up or resume at full price from
   existing funds. Before the next resume: claim fresh Sepolia ETH
   (Google Cloud faucet) → swap via the official Reactive faucet → new
   lREACT, then `depositTo()`. Alternatively run a SHORT window on
   leftover reserves only if ticks are still firing. Flag for the main
   session: funding must be refreshed before 1 Dec, and the 6 Dec 03:00
   WIB submission deadline leaves at most ~5 more daily windows.

## Session 9 — 2026-12-01 (rescue session, ~07:38–08:10 WIB)

1. **State re-verified at Lasna block 9,655,666:** deployer 0.0052672 lREACT (Lasna) + 0.009999745 ETH (Sepolia leftover); reactive PAUSED, callbacksRequested=122, reserves 0.3284896; vault savesExecuted=0, reserves 0.2. Faucets checked: Alchemy/QuickNode/Chainstack all require mainnet ETH/activity (dev wallet has 0 mainnet ETH) → ineligible; Google Cloud faucet needs the user's signed-in browser session; pk910 needs interactive browser mining. No fresh claim was needed — the Sepolia leftover funded this refill.
2. **Refill executed:** swap via official Reactive faucet `request(address)` (Sepolia 0x9b9BB25f1A81078C544C829c5EB7822d747Cf434), 0.0095 ETH → +0.9975 lREACT, tx `0xa2ae202e4baea61b996bf928d4448d3c6799f40e3030f874e6083aae16f5ce1c` (Sepolia block 12265461, success). depositTo: +0.6 lREACT reactive reserves tx `0x758354e3dafaf64fd1c63e0068b5acc1fdba5ea97a8dbcea7137b73724f5b826`; +0.1 lREACT vault reserves tx `0xf4f9e9ad6034346994bdee6e6f1be6114275c8a16d7512e8aa54016986003715` (both success, 150/50 gwei). Reserves after: reactive 0.9284896, vault 0.3.
3. **Resume executed:** tx `0xc886d52822167f1ca7eddf1e3ff07d470966ac72d7ae6dcb30773b4fad878bc4` (block 9,655,807, success, 200/100 gwei); `active=true` verified.
4. **Monitor:** 25 checks × ~60s (log `~/workspace/goals/reactive-omni-buildathon/hidden_files/check-2026-12-01-rescue.log`). Cron100 ticks fired normally: callbacksRequested 122 → **137** (15 new requests), reserves drew down ~0.014/tick as expected. **Result: still ZERO deliveries — savesExecuted=0, totalSaved=0.** Cumulative: 137 requests across 9 sessions, 0 callbacks delivered by Lasna validators. The failure is network-side, not contract-side (request leg proven on-chain every session).
5. **Paused again:** `pause()` tx `0x94713231158cc579b17d82970ff8426443bf5897c4e9c0156a30f4176c0c6443` (block 9,657,382, success, 150/50 gwei); `active=false` verified. Final state (block 9,657,390): deployer 0.2764256 lREACT; reactive reserves ≈ 0.7186; callbacksRequested=137; savesExecuted=0.
6. **Submission prep:** local git repo ready (2 commits: project + reactive-lib-omni submodule pin); paste-ready BUIDL fields at `~/workspace/goals/reactive-omni-buildathon/files/submission-fields.md`. Remaining submission steps are browser/account steps (GitHub repo create+push, demo video <3 min, DoraHacks BUIDL create+Submit) — deadline 6 Dec 2026 03:00 WIB. Judging risk: the official "Execution" criterion says entries without reactive transactions AND their callbacks on-chain "aren't scored further" — with 0 delivered callbacks this is an existential scoring risk that only a validator-side delivery can cure; one more resume window closer to the deadline remains possible with current funds (deployer 0.276 + reserves 0.719 support ~50 more ticks).
