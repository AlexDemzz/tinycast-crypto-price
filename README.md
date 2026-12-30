# Crypto Price for Tinycast

Crypto prices in the [Tinycast](https://github.com/abue-ammar/tinycast) launcher and the menu bar.

This is a native Swift take on Raycast's
[Crypto Price](https://github.com/raycast/extensions/tree/main/extensions/crypto-price) by gutenye.
Prices come from [CoinGecko](https://www.coingecko.com).

> [!IMPORTANT]
> Release builds of Tinycast can't run native extensions yet. Until they can, this needs
> **Tinycast Dev**, a debug build that you make yourself. It has its own settings and can stay next
> to the normal app.

| Command | |
| --- | --- |
| Crypto Prices | Your coins, the top 50, and a search over every coin on CoinGecko. |
| Crypto Price in Menu Bar | The pinned coins, refreshed every minute. |

Set the coins and the currency in the extension's settings. In `BTC ETH | SOL`, the coins before the
bar are pinned to the menu bar and the others are in its menu.

## Install

You need an Apple silicon Mac with macOS 26 or later, and Xcode 27.

1. Build Tinycast Dev at the commit in `TINYCAST_COMMIT`, following Tinycast's
   [development guide](https://github.com/abue-ammar/tinycast/blob/main/docs/development.md).
2. In its **Settings › Extensions**, turn on **Enable Extensions**, then
   **Developer Mode › Run bundles from the developer folder**.
3. Build the extension and link it into the developer folder:

   ```sh
   ./scripts/pack.sh --link
   ```

Run the script again after a change. `swift test` runs the tests.

Tinycast's [roadmap](https://tinycast.dev/roadmap/) has a built-in extension store and a public SDK.
Neither is out yet.

## Limits

CoinGecko's public API allows only a few requests a minute. When it refuses one, the last prices stay
on screen with their time.

## Credits

- [Crypto Price](https://github.com/raycast/extensions/tree/main/extensions/crypto-price) for Raycast,
  by gutenye and contributors (MIT): the idea, the default coins and the `BTC | ETH` syntax. This
  version is a rewrite and has none of its code.
- [Tinycast](https://github.com/abue-ammar/tinycast) by Abue Ammar (AGPL-3.0):
  `Sources/TinycastProtocol` is copied from it.
- [ogdakke/tinycast-extensions](https://github.com/ogdakke/tinycast-extensions) (AGPL-3.0):
  `Sources/ExtensionKit` and the scripts come from it.

This project isn't affiliated with Tinycast, Raycast or CoinGecko.

## License

[AGPL-3.0](LICENSE), the license of the Tinycast code it includes.
