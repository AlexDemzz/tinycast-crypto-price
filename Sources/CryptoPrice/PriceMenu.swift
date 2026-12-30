import ExtensionKit
// Foundation has a Host too.
import class ExtensionKit.Host
import Foundation

struct PriceMenu: Command {
    private static let settings = "settings"

    let watchlist: Watchlist
    let market: Market
    let format: PriceFormat
    let showsChange: Bool
    let cache: StoredFile<Snapshot>

    func show(on host: Host) async {
        let saved = cache.load(for: market, watchlist)
        if let saved, saved.isFresh {
            return host.render(.menuBar(menu(saved, problem: nil)))
        }
        do {
            let coins = try await market.coins(symbols: watchlist.symbols)
            let snapshot = Snapshot(
                currency: market.currency, symbols: watchlist.symbols, coins: coins, date: .now)
            try? cache.save(snapshot)
            host.render(.menuBar(menu(snapshot, problem: nil)))
        } catch {
            host.render(.menuBar(menu(saved, problem: explain(error))))
        }
    }

    func handle(_ input: ExtensionWire.Input, on host: Host) async {
        guard case .action(let action) = input else { return }
        if action == Self.settings {
            _ = try? await host.request(.openSettings)
        } else if let page = URL(string: action) {
            await host.open(page)
        }
    }

    func menu(_ snapshot: Snapshot?, problem: String?) -> ExtensionUI.MenuBar {
        let coins = snapshot?.coins ?? []
        let pinned = coins.filter { watchlist.pinned.contains($0.ticker) }
        let others = coins.filter { !watchlist.pinned.contains($0.ticker) }
        let missing = snapshot.map { shown in
            watchlist.symbols.filter { symbol in !shown.coins.contains { $0.ticker == symbol } }
        } ?? []

        var sections = pinned.map { coin in
            ExtensionUI.MenuBar.Section(
                title: coin.name,
                items: [
                    row(coin, title: format.price(coin.price)),
                    .label("High 24h: \(format.price(coin.high))"),
                    .label("Low 24h: \(format.price(coin.low))"),
                    .label("Volume 24h: \(format.amount(coin.volume))"),
                ])
        }
        if !others.isEmpty {
            sections.append(.init(items: others.map { row($0, title: "\($0.ticker)  \(format.price($0.price))") }))
        }
        var footer: [ExtensionUI.MenuBar.Item] = []
        if let problem { footer.append(.label(problem)) }
        if !missing.isEmpty { footer.append(.label("Not found: \(missing.joined(separator: ", "))")) }
        if let snapshot {
            footer.append(.label("CoinGecko, \(format.time(snapshot.date))"))
        }
        footer.append(
            .action(id: Self.settings, title: "Settings…", shortcut: .init(key: ",", modifiers: [.command])))
        sections.append(.init(items: footer))

        return .init(
            title: pinned.isEmpty ? "Crypto –" : pinned.map(title).joined(separator: "  "),
            tooltip: problem ?? "Crypto prices", sections: sections)
    }

    private func title(_ coin: Coin) -> String {
        let price = "\(coin.ticker) \(format.price(coin.price))"
        return showsChange ? "\(price) \(format.change(coin.change))" : price
    }

    private func row(_ coin: Coin, title: String) -> ExtensionUI.MenuBar.Item {
        .action(
            id: coin.page.absoluteString, title: "\(title)  (\(format.change(coin.change)))",
            image: .symbol(
                (coin.change ?? 0) < 0 ? "arrow.down.right" : "arrow.up.right",
                tint: PriceFormat.color(coin.change)))
    }
}
