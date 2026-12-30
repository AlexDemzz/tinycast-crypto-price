import ExtensionKit
import Foundation

struct Coin: Codable, Equatable, Sendable {
    let id: String
    let symbol: String
    let name: String
    let image: URL?
    let price: Double?
    let high: Double?
    let low: Double?
    let change: Double?
    let volume: Double?
    let marketCap: Double?
    let rank: Int?

    private enum CodingKeys: String, CodingKey {
        case id, symbol, name, image
        case price = "current_price"
        case high = "high_24h"
        case low = "low_24h"
        case change = "price_change_percentage_24h"
        case volume = "total_volume"
        case marketCap = "market_cap"
        case rank = "market_cap_rank"
    }

    var ticker: String { symbol.uppercased() }
    var page: URL { URL(string: "https://www.coingecko.com/en/coins")!.appending(path: id) }
}

/// CoinGecko's public API, which needs no key but allows only a few requests a minute.
struct Market: Sendable {
    private static let base = URL(string: "https://api.coingecko.com/api/v3")!
    private static let searchLimit = 25
    /// The most CoinGecko sends at once.
    private static let pageSize = 250

    let currency: String

    /// In the order of `symbols`. One CoinGecko doesn't know is left out.
    func coins(symbols: [String]) async throws -> [Coin] {
        // Many tokens share a symbol; `top` picks the largest.
        let found = try await markets([
            .init(name: "symbols", value: symbols.joined(separator: ",").lowercased()),
            .init(name: "include_tokens", value: "top"),
        ])
        return symbols.compactMap { symbol in found.first { $0.ticker == symbol } }
    }

    /// The largest coins and those of `watchlist`, in one request unless it names a small coin.
    func overview(_ watchlist: Watchlist) async throws -> Snapshot {
        var found = try await markets([.init(name: "per_page", value: String(Self.pageSize))])
        let missing = watchlist.symbols.filter { symbol in !found.contains { $0.ticker == symbol } }
        if !missing.isEmpty {
            found += try await coins(symbols: missing)
        }
        return Snapshot(currency: currency, symbols: watchlist.symbols, coins: found, date: .now)
    }

    func search(_ text: String) async throws -> [Coin] {
        struct Matches: Decodable {
            struct Match: Decodable { let id: String }
            let coins: [Match]
        }
        let matches: Matches = try await get("search", [.init(name: "query", value: text)])
        let ids = matches.coins.prefix(Self.searchLimit).map(\.id)
        guard !ids.isEmpty else { return [] }
        let found = try await markets([.init(name: "ids", value: ids.joined(separator: ","))])
        return ids.compactMap { id in found.first { $0.id == id } }
    }

    private func markets(_ query: [URLQueryItem]) async throws -> [Coin] {
        try await get("coins/markets", [.init(name: "vs_currency", value: currency.lowercased())] + query)
    }

    private func get<Result: Decodable>(_ path: String, _ query: [URLQueryItem]) async throws -> Result {
        var request = URLRequest(url: Self.base.appending(path: path).appending(queryItems: query))
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: return try JSONDecoder().decode(Result.self, from: data)
        case 429: throw Problem("CoinGecko's request limit was reached. Try again in a minute.")
        default: throw Problem("CoinGecko didn't answer as expected.")
        }
    }
}
