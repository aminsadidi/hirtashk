# Platform: Myket purchases (M3-e)

Payments go **only** through `addons/MyketInAppBilling` (never edited here). Code is in `src/platform/store/`:

| File | Role |
|---|---|
| `store_backend.gd` | Interface: `init(skus)`, `purchase(sku)`, `consume(sku, token)`, `query_owned()`, `is_available()`; signals `connected`, `products_loaded`, `purchase_finished`, `consume_finished`, `owned_loaded`. Base class = "unavailable". |
| `myket_backend.gd` | Wraps the addon singleton. Available only on Android + Myket plugin + public key set. |
| `fake_backend.gd` | Editor/tests: instant success, `mode = "cancel" / "fail"`, prices show as `TEST`. |
| `store.gd` | Picks the backend (Myket, else Fake in the editor, else unavailable), catalog, pure `Store.grant(sku, profile)`, buy / restore, idempotency. |
| `purchase_ledger.gd` | `user://purchases.json`: processed tokens + starter-pack flag. |

Screen: `scenes/shop/shop_screen.tscn` (menu button «فروشگاه»).

## Products (SKU ids to create in the Myket panel)

| SKU | Type | Contents |
|---|---|---|
| `coins_small` / `coins_medium` / `coins_large` / `coins_huge` | consumable | 150 / 330 / 720 / 2000 coins; the first purchase of each gives double (`Store.FIRST_BUY`, kept in `Profile.first_buys`) |
| `month_card` | consumable | 50 gems now + 10 gems a day for 30 days (missed days add up; buying again extends) |
| `gems_small` / `gems_medium` / `gems_large` / `gems_huge` | consumable | 60 / 130 / 270 / 700 gems; first purchase double, same rule |
| `gold_chest` | consumable | one gold chest (purchase refused before paying if all 4 slots are full) |
| `starter_pack` | non-consumable (one-time) | 300 coins + 1 silver chest (also needs a free slot) |
| `event_pack` / `event_pack_big` | consumable | 200 gems + 300 coins / 400 gems + 800 coins + 1 gold chest, plus copies of the occasion's hero card. Shown only on the days in `src/core/progress/occasion.gd` (12 a year, Persian calendar, automatic), once each per occasion, next to one free gift |

Prices come from Myket (`querySkuDetailsForProducts`), set them in the panel; the UI shows «—» when unavailable.
Display names/descriptions in the panel are free text. The in-game names are in `assets/i18n/strings.csv` (`SHOP_NAME_*`).

## Public key (not a secret, not hard-coded)

Copy the RSA public key from the Myket developer panel (in-app billing section) into the project setting
`hirtashk/myket_public_key` (the `[hirtashk]` section of `project.godot`, `myket_public_key="..."`).
It is empty by default, so with no key the shop reports "unavailable" on a phone. The key only lets the
client library do a basic signature check; the **real** purchase verification (order/token check against Myket's
server API with the developer access token) is done by the private game server. Never put the access token in this repo.

## Server-side verification

Before granting a **new** purchase token (not in the ledger or `SaveData.granted_tokens`), `Store` asks a
`PurchaseVerifier` (`purchase_verifier.gd`; `ServerPurchaseVerifier` in `server_purchase_verifier.gd`). The latter opens a
short-lived `OnlineClient` connection (same guest identity/hello as online play), sends `verify_purchase`
(`docs/online-protocol.md`), waits at most 10 s for the matching `purchase_verified`, then disconnects.

| Result | Meaning | Store does |
|---|---|---|
| `valid` | server confirmed with Myket | grants as usual |
| `unknown` | no `server_url`, offline, timeout, `not_configured`, `unavailable`, `bad_request`, any error | grants as usual (guest/offline play must keep working) |
| `invalid` | `not_found`, `not_purchased`, or `token_used` for a consumable | no grant, token not recorded, **not consumed** (Myket state untouched), status `rejected` |

`token_used` on the non-consumable `starter_pack` is `unknown`: a legitimate owner reinstalling with a new guest id must still be able to restore.
Already-granted tokens never go to the server. While verifying, the store stays busy (no concurrent buy/restore); recover/restore
verify owned items one by one. Without `server_url` the null verifier (always `unknown`) is used.

## Behavior

- Grant happens once per purchase token (ledger in `user://purchases.json`), then consumables are consumed
  (Myket `consume(sku)`). Unconsumed consumables found on connect/restore with an unseen token are granted once
  and consumed (recovers a crash between payment and grant); already-processed tokens are only consumed.
- Before `purchase(sku)` a pending marker for the sku is saved in the ledger; the token of every granted purchase
  is also kept in the save itself (`SaveData.granted_tokens`), written together with the reward, so a crash
  between the two files can neither double-grant nor lose a grant.
- Restore («بازیابی خریدها») and the check on connect: an owned `starter_pack` whose token was never granted
  (pending marker, or a fresh install whose save never got it) is granted once; one already granted only sets
  the local flag. Consumables are never re-granted.

## Android export

The addon's export plugin (`export_plugin.gd`) adds the AAR libraries and Gradle dependencies automatically.
To use it:

1. Project > Install Android Build Template (Gradle build), and enable **Use Gradle Build** in the Android export preset.
2. The plugin `MyketInAppBilling` is already enabled in `project.godot` (`editor_plugins`); the preset needs no extra checkbox.
3. Permissions: the addon declares none in its own manifest. The Myket billing client AAR merges the one permission
   it needs (`ir.mservices.market.BILLING`) plus the `<queries>` entry for Myket; do not add others by hand.
   Check the merged manifest of the first build.
   Online play needs `INTERNET`: the export preset already has `permissions/internet=true` (checked), so nothing
   else is added. The server address is the project setting `hirtashk/server_url` (empty = online button disabled).
4. Test on a phone with Myket installed, signed with the same key/package as registered in the Myket panel, using the
   Myket test/sandbox flow.

## Game clock (anti-cheat)
- `GameClock.now()` replaces the device clock for rewards, daily resets, the weekly event and gem prices. Time = last internet time + Android `SystemClock.elapsedRealtime()`, so changing the phone's date does nothing, online or offline.
- `ClockSync` reads the `Date` header of `/cdn-cgi/trace` on our domain (answered by the Cloudflare edge, never reaches the Worker, no quota), then Google as a fallback. About one request per app start.
- After a reboot without internet the clock continues from the last saved time (never ahead) until the next connection.
- Not covered: rooted devices that edit the save files. Levels are cosmetic, so this is accepted.
