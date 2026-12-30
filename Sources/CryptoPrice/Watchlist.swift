import Foundation

/// The coins preference, such as `BTC ETH | SOL`: the ones before the bar are pinned.
struct Watchlist: Equatable {
    static let fallback = "BTC | ETH BNB SOL XRP"

    let pinned: [String]
    let others: [String]

    var symbols: [String] { pinned + others }

    init(_ text: String) {
        let parts = text.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
        var seen: Set<String> = []
        let groups = parts.map { part in
            part.split { !$0.isLetter && !$0.isNumber }
                .map { $0.uppercased() }
                .filter { seen.insert($0).inserted }
        }
        let all = groups.flatMap(\.self)
        guard !all.isEmpty else {
            self.init(Self.fallback)
            return
        }
        // Without a bar, or with nothing before it, the first coin is pinned.
        let count = groups.count > 1 ? max(groups[0].count, 1) : 1
        self.init(pinned: Array(all.prefix(count)), others: Array(all.dropFirst(count)))
    }

    private init(pinned: [String], others: [String]) {
        self.pinned = pinned
        self.others = others
    }
}
