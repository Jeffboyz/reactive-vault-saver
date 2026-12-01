# Riset Reactive Network — ringkasan (25 Nov 2026)

Sumber: dokumentasi resmi `dev.reactive.network` (Reactive Contracts, Callback
Contracts, Origins & Destinations, Reactive Mainnet/Lasna Testnet), blog resmi
Reactive (Omni fork launch), dan repo GitHub `Reactive-Network/reactive-lib-omni`
+ `Reactive-Network/testnet-faucet`.

## Jaringan Lasna (testnet, arsitektur "Omni")

| Item | Nilai |
|---|---|
| RPC | `https://lasna-omni-rpc.rnk.dev` (terverifikasi hidup; `lasna-rpc.rnk.dev` tidak merespons saat dicek) |
| Chain ID | 5318007 |
| Native token | lREACT |
| Explorer | https://lasna-omni.reactscan.net |
| System contract (Omni) | `0x8888888888888888888888888888888888888888` |
| Legacy system contract (emitter CRON) | `0x0000000000000000000000000000000000fffFfF` |
| Callback proxy di Lasna | = system contract `0x8888…8888` (Lasna adalah origin DAN destination yang valid) |

Catatan Omni: tidak ada lagi RVM/dual deployment — reactive contract adalah
kontrak Solidity biasa; tooling standar (Foundry/Hardhat) langsung jalan.

## Pola kontrak (library resmi `reactive-lib-omni`, impor `@reactive/src/...`)

- **Reactive contract**: inherit `AbstractReactive`, subscribe via
  `SYSTEM.subscribe(chainId, contract, topic0..3)` (wildcard `REACTIVE_IGNORE`),
  implement `react(LogRecord) external onlySystem`, minta callback via
  `SYSTEM.requestCallbackV_1_0({chainId, recipient, gasLimit, payload})`.
  Argumen pertama payload WAJIB `address` placeholder `address(0)` — network
  menimpanya dengan alamat reactive contract (autentikasi di tujuan).
- **Callback/destination contract**: inherit `AbstractCallback(proxy, sender)`,
  fungsi callback diguard ganda `onlyServiceProvider` + `onlyCallbackSender`.
  Urutan deploy: reactive → callback → setter recipient di reactive → fund dua-duanya.
- Billing: reactive contract membayar reactive tx (REACT/lREACT); kontrak tujuan
  membayar eksekusi callback dalam token native chain tujuan. Kontrak yang
  berutang (debt) berhenti menerima apa pun sampai lunas.

## CRON (pemicu terjadwal bawaan protokol)

Legacy system contract meng-emit event `Cron` per interval blok di Lasna:

| Event | Interval | topic0 |
|---|---|---|
| Cron1 | ~1 dtk | `0xf02d6ea5…b514` |
| Cron10 | ~10 dtk | `0x04463f7c…b687` |
| Cron100 | ~2 mnt | `0xb49937fb…3c70` |
| Cron1000 | ~17 mnt | `0xe20b3129…5e3f4` |
| Cron10000 | ~3 jam | `0xd214e1d8…7a56` |

## Faucet lREACT (resmi)

Tidak ada faucet web gratis langsung. Mekanisme resminya adalah **swap**:
kirim Sepolia ETH ke kontrak faucet → terima lREACT di Lasna, rate
**1 ETH → 100 lREACT** (maks 5 ETH/tx):

- Ethereum Sepolia: `0x9b9BB25f1A81078C544C829c5EB7822d747Cf434` — `request(address)` sambil mengirim ETH.
- Base Sepolia: `0x2afaFD298b23b62760711756088F75B7409f5967` — pola sama.

### Hambatan pendanaan dari VM ini (status 25 Nov 2026)

Wallet dev butuh Sepolia ETH dulu, dan semua jalur faucet Sepolia yang dicek
butuh interaksi manusia/akun:

- PoW faucet pk910 (sepolia-faucet.pk910.de): mining cryptonight di browser,
  **captcha wajib untuk memulai sesi** (`requiredForStart: true`) + hashrate
  dibatasi 1000 H/s → tidak bisa headless dari VM.
- Alchemy / Chainlink / Coinbase (Base) / Google Cloud / QuickNode faucet:
  semuanya butuh login akun (Google/Coinbase/dll.) atau verifikasi sosial.
- thirdweb universal faucet: butuh connect wallet di browser.

→ Deploy end-to-end menunggu satu langkah user: klaim Sepolia ETH (chain mana
pun di atas) dari akunnya sendiri ke alamat wallet dev, ATAU minta lREACT via
komunitas/Discord Reactive dengan akunnya. Detail alamat ada di DEPLOYMENT.md.
