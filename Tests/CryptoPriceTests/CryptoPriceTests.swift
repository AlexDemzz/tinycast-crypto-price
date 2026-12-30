import ExtensionKit
import Foundation
import Testing
import TinycastProtocol

@testable import crypto_price

struct WatchlistTests {
    @Test(arguments: [
        ("BTC | ETH SOL", ["BTC"], ["ETH", "SOL"]),
        ("btc eth | sol", ["BTC", "ETH"], ["SOL"]),
        ("BTC, ETH, SOL", ["BTC"], ["ETH", "SOL"]),
        ("| ETH SOL", ["ETH"], ["SOL"]),
        ("BTC | btc ETH ETH", ["BTC"], ["ETH"]),
        ("BTC ETH |", ["BTC", "ETH"], []),
        ("  ", ["BTC"], ["ETH", "BNB", "SOL", "XRP"]),
    ])
    func splitsAtTheBar(_ text: String, _ pinned: [String], _ others: [String]) {
        let watchlist = Watchlist(text)
        #expect(watchlist.pinned == pinned)
        #expect(watchlist.others == others)
    }
}

struct PriceFormatTests {
    private let format = PriceFormat(currency: "USD", locale: Locale(identifier: "en_US"))

    @Test(arguments: [
        (45_618.4, "$45,618"), (429.7, "$429.70"), (0.699911, "$0.6999"), (0.70002, "$0.70"), (0.0000036, "$0.0000036"),
    ])
    func keepsUsefulDigits(_ price: Double, _ text: String) {
        #expect(format.price(price) == text)
    }

    @Test func signsTheChange() {
        #expect(format.change(1.06152) == "+1.06%")
        #expect(format.change(-0.21) == "-0.21%")
    }
}

struct PriceMenuTests {
    private func menu(_ coins: String, showing json: String, problem: String? = nil) throws -> ExtensionUI.MenuBar {
        let watchlist = Watchlist(coins)
        let menu = PriceMenu(
            watchlist: watchlist, market: Market(currency: "USD"),
            format: PriceFormat(currency: "USD", locale: Locale(identifier: "en_US")), showsChange: true,
            cache: StoredFile("unused.json", in: .temporaryDirectory))
        let found = try JSONDecoder().decode([Coin].self, from: Data(json.utf8))
        return menu.menu(
            .init(currency: "USD", symbols: watchlist.symbols, coins: found, date: .now), problem: problem)
    }

    private let bitcoin = """
        {"id":"bitcoin","symbol":"btc","name":"Bitcoin","current_price":45618,"high_24h":null,
         "price_change_percentage_24h":-1.5}
        """

    @Test func titleShowsOnlyPinnedCoins() throws {
        let ether = #"{"id":"ethereum","symbol":"eth","name":"Ethereum","current_price":1471.2}"#
        #expect(try menu("BTC | ETH", showing: "[\(bitcoin),\(ether)]").title == "BTC $45,618 -1.50%")
    }

    @Test func namesUnknownCoinsAndKeepsOldPricesOnFailure() throws {
        let menu = try menu("BTC | NOPE", showing: "[\(bitcoin)]", problem: "Offline")
        let titles = menu.sections.flatMap(\.items).map(\.title)
        #expect(titles.contains("Not found: NOPE"))
        #expect(titles.contains("Offline"))
        #expect(menu.title == "BTC $45,618 -1.50%")
    }
}

struct SnapshotTests {
    private func snapshot(_ symbols: [String]) throws -> Snapshot {
        let json = """
            [{"id":"wrapped-ether","symbol":"weth","name":"Wrapped Ether"},
             {"id":"ethereum","symbol":"eth","name":"Ethereum"},
             {"id":"eth-clone","symbol":"eth","name":"Clone"}]
            """
        let coins = try JSONDecoder().decode([Coin].self, from: Data(json.utf8))
        return Snapshot(currency: "USD", symbols: symbols, coins: coins, date: .now)
    }

    @Test func followsTheLargestCoinOfASymbolInWatchlistOrder() throws {
        #expect(try snapshot(["ETH", "NOPE", "WETH"]).followed.map(\.id) == ["ethereum", "wrapped-ether"])
    }

    @Test func searchPutsExactSymbolsFirst() throws {
        #expect(try snapshot([]).search("eth").map(\.id) == ["ethereum", "eth-clone", "wrapped-ether"])
    }
}

struct ManifestTests {
    @Test func isValid() throws {
        let file = URL(filePath: #filePath).appending(path: "../../../extension.json").standardizedFileURL
        _ = try ExtensionManifest.validated(from: Data(contentsOf: file))
    }
}
