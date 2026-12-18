//
//  HijriDateText.swift
//  NamazVakti
//
//  The ezanvakti API reports the Hijri date as Turkish text ("17 Safer 1448").
//  This re-renders it with localized month names for other languages.
//

import Foundation

enum HijriDateText {
    /// Turkish month names (diacritics folded, lowercased) in calendar order.
    private static let turkishMonths = [
        "muharrem", "safer", "rebiulevvel", "rebiulahir",
        "cemaziyelevvel", "cemaziyelahir", "recep", "saban",
        "ramazan", "sevval", "zilkade", "zilhicce"
    ]

    static func localized(from apiText: String, locale: Locale = .current) -> String {
        guard locale.language.languageCode?.identifier != "tr" else { return apiText }

        let parts = apiText.split(separator: " ")
        guard parts.count == 3,
              let day = Int(parts[0]),
              let year = Int(parts[2]) else { return apiText }

        let folded = parts[1].folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "tr_TR"))
            .lowercased()
        guard let index = turkishMonths.firstIndex(of: folded) else { return apiText }

        var calendar = Calendar(identifier: .islamicCivil)
        calendar.locale = locale
        let symbols = calendar.monthSymbols
        guard symbols.indices.contains(index) else { return apiText }

        return "\(day.formatted(.number.locale(locale))) \(symbols[index]) \(year.formatted(.number.grouping(.never).locale(locale)))"
    }
}
