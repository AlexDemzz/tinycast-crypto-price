import ExtensionKit
import Foundation

struct PriceFormat: Sendable {
    let currency: String
    let locale: Locale

    func price(_ value: Double?) -> String {
        guard let value else { return "–" }
        let style = FloatingPointFormatStyle<Double>.Currency(code: currency, locale: locale)
        return switch abs(value) {
        case 1000...: value.formatted(style.precision(.fractionLength(0)))
        case 1...: value.formatted(style.precision(.fractionLength(2)))
        default: value.formatted(style.precision(.significantDigits(2...4)))
        }
    }

    /// `points` is already a percentage, as CoinGecko sends it.
    func change(_ points: Double?) -> String {
        guard let points else { return "–" }
        return (points / 100).formatted(
            .percent.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false)).locale(locale))
    }

    func amount(_ value: Double?) -> String {
        guard let value else { return "–" }
        return value.formatted(
            .currency(code: currency).notation(.compactName).precision(.significantDigits(1...4)).locale(locale))
    }

    func time(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
    }

    static func color(_ change: Double?) -> ExtensionUI.Color {
        switch change ?? 0 {
        case 0.005...: .green
        case ...(-0.005): .red
        default: .gray
        }
    }
}
