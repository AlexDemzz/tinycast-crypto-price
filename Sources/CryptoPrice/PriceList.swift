import ExtensionKit
// Foundation has a Host too.
import class ExtensionKit.Host
import Foundation

actor PriceList: Command {
    private static let reload = "reload"
    private static let topCount = 50

    private let watchlist: Watchlist
    private let market: Market
    private let format: PriceFormat
    private let cache: StoredFile<Snapshot>
    private var query = ""
    private var overview: Snapshot?
    /// Why the last refresh failed, until the next one starts.
    private var problem: (any Error)?
    /// Coins outside the overview, for the current query only.
    private var remote: [Coin] = []
    private var refresh: Task<Void, Never>?
    private var lookup: Task<Void, Never>?

    init(watchlist: Watchlist, market: Market, format: PriceFormat, cache: StoredFile<Snapshot>) {
        self.watchlist = watchlist
        self.market = market
        self.format = format
        self.cache = cache
        overview = cache.load(for: market, watchlist)
    }

    func show(on host: Host) async {
        overview?.isFresh == true ? render(on: host) : reload(on: host)
    }

    func preview(of item: String) async throws -> ExtensionUI.Detail? {
        guard let coin = coins.first(where: { $0.id == item }) else { return nil }
        return .init(
            markdown: "### \(coin.name)",
            metadata: [
                .init(label: "Price", value: format.price(coin.price)),
                .tags(
                    label: "24h change",
                    values: [.init(format.change(coin.change), color: PriceFormat.color(coin.change))]),
                .init(label: "24h high", value: format.price(coin.high)),
                .init(label: "24h low", value: format.price(coin.low)),
                .separator,
                .init(label: "24h volume", value: format.amount(coin.volume)),
                .init(label: "Market cap", value: format.amount(coin.marketCap)),
                .init(label: "Rank", value: coin.rank.map { "#\($0)" } ?? "–"),
            ])
    }

    func handle(_ input: ExtensionWire.Input, on host: Host) async {
        switch input {
        case .search(let text, _):
            let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard text != query else { return }
            query = text
            search(on: host)
        case .action(Self.reload):
            reload(on: host)
        case .action(let action):
            await perform(action, on: host)
        default:
            break
        }
    }

    private var coins: [Coin] { (overview?.coins ?? []) + remote }

    private var sections: [(title: String?, coins: [Coin])] {
        guard query.isEmpty else {
            let local = overview?.search(query) ?? []
            return [(nil, local.isEmpty ? remote : local)]
        }
        guard let overview else { return [] }
        let followed = overview.followed
        // Rows are told apart by coin, so one can't be in both sections.
        return [
            ("My Coins", followed),
            ("Top \(Self.topCount)", overview.coins.prefix(Self.topCount).filter { !followed.contains($0) }),
        ]
    }

    // Both tasks run beside later messages, so the next key press can replace a lookup.

    private func reload(on host: Host) {
        refresh?.cancel()
        problem = nil
        render(on: host, isLoading: true)
        refresh = Task {
            do {
                let fresh = try await market.overview(watchlist)
                guard !Task.isCancelled else { return }
                overview = fresh
                try? cache.save(fresh)
                // The query can predate the first prices.
                sections.contains { !$0.coins.isEmpty } ? render(on: host) : search(on: host)
            } catch {
                guard !Task.isCancelled else { return }
                problem = error
                render(on: host)
            }
        }
    }

    private func search(on host: Host) {
        guard overview != nil else { return render(on: host, isLoading: problem == nil) }
        remote = []
        guard sections.allSatisfy(\.coins.isEmpty), !query.isEmpty else { return render(on: host) }
        lookup?.cancel()
        render(on: host, isLoading: true)
        let query = query
        lookup = Task {
            do {
                try await Task.sleep(for: .milliseconds(400))
                let found = try await market.search(query)
                guard !Task.isCancelled, query == self.query else { return }
                remote = found
                render(on: host)
            } catch {
                guard !Task.isCancelled, query == self.query else { return }
                render(on: host, failure: error)
            }
        }
    }

    private func render(on host: Host, isLoading: Bool = false, failure: (any Error)? = nil) {
        let failure = failure ?? problem
        let shown = sections.filter { !$0.coins.isEmpty }
        let emptyState: ExtensionUI.EmptyState? =
            if !shown.isEmpty || isLoading {
                nil
            } else if let failure {
                .init(
                    kind: .failure, title: "Couldn't load prices", message: explain(failure),
                    action: .init(id: Self.reload, title: "Try Again"))
            } else {
                .init(kind: .noMatches, title: "No coin matches “\(query)”")
            }
        // Old prices stay on screen when a refresh fails, so say how old they are.
        let age = problem == nil ? nil : overview.map { "Prices from \(format.time($0.date))" }
        host.render(
            .list(
                .init(
                    sections: shown.map { section in
                        .init(title: section.title, subtitle: age, items: section.coins.map(item))
                    },
                    isLoading: isLoading, handlesSearch: true, searchPlaceholder: "Search any coin",
                    emptyState: emptyState, showsPreview: true)))
    }

    private func item(for coin: Coin) -> ExtensionUI.List.Item {
        .init(
            id: coin.id, title: coin.name, subtitle: coin.ticker,
            image: coin.image.map { .init(.remote($0), mask: .circle) } ?? .symbol("bitcoinsign.circle"),
            accessories: [
                .text(format.price(coin.price)),
                .tag(format.change(coin.change), color: PriceFormat.color(coin.change)),
            ],
            actions: [
                .init(id: "copy:\(coin.id)", title: "Copy Price"),
                .init(
                    id: "open:\(coin.id)", title: "Open in CoinGecko",
                    shortcut: .init(key: "return", modifiers: [.command])),
                .init(id: Self.reload, title: "Reload", shortcut: .init(key: "r", modifiers: [.command])),
            ])
    }

    private func perform(_ action: String, on host: Host) async {
        let parts = action.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2,
            let coin = coins.first(where: { $0.id == parts[1] })
        else { return }
        switch parts[0] {
        case "copy":
            let price = format.price(coin.price)
            await host.copy(price, hud: "Copied \(price)")
        case "open": await host.open(coin.page)
        default: break
        }
    }
}
