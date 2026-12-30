import ExtensionKit

let host = Host.standardIO()
await host.run { start in
    func text(_ name: String) -> String? {
        if case .text(let value)? = start.preferences[name] { value } else { nil }
    }
    let watchlist = Watchlist(text("coins") ?? "")
    let currency = text("currency") ?? "EUR"
    let market = Market(currency: currency)
    let format = PriceFormat(currency: currency, locale: .init(identifier: start.locale))
    return switch start.command {
    case "prices":
        PriceList(
            watchlist: watchlist, market: market, format: format,
            cache: StoredFile("overview.json", in: start.dataFolder))
    case "menu":
        PriceMenu(
            watchlist: watchlist, market: market, format: format,
            showsChange: start.commandPreferences?["shows-change"] == .bool(true),
            cache: StoredFile("menu.json", in: start.dataFolder))
    default: nil
    }
}
