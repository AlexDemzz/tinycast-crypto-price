import ExtensionKit
import Foundation

/// The last prices of a command, kept to spare CoinGecko's request limit and to show offline.
struct Snapshot: Codable, Sendable {
    /// CoinGecko itself refreshes about once a minute.
    private static let freshness: TimeInterval = 45

    let currency: String
    let symbols: [String]
    let coins: [Coin]
    let date: Date

    var isFresh: Bool { abs(date.timeIntervalSinceNow) < Self.freshness }

    /// In the order of the watchlist. `coins` is sorted by size, so the largest wins a shared symbol.
    var followed: [Coin] {
        symbols.compactMap { symbol in coins.first { $0.ticker == symbol } }
    }

    func search(_ text: String) -> [Coin] {
        let exact = coins.filter { $0.ticker.caseInsensitiveCompare(text) == .orderedSame }
        let others = coins.filter { coin in
            !exact.contains(coin)
                && [coin.ticker, coin.name].contains { $0.localizedStandardContains(text) }
        }
        return exact + others
    }
}

extension StoredFile<Snapshot> {
    /// Nil when it holds another currency or other coins.
    func load(for market: Market, _ watchlist: Watchlist) -> Snapshot? {
        load().flatMap { $0.currency == market.currency && $0.symbols == watchlist.symbols ? $0 : nil }
    }
}
