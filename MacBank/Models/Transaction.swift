//
//  Transaction.swift
//  MacBank
//

import Foundation

enum TransactionType: String, CaseIterable, Identifiable {
    case credit = "C"
    case debit = "D"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .credit: return "Inkomst"
        case .debit: return "Uitgave"
        }
    }
}

struct Transaction: Identifiable {
    let id: Int
    let rekening: String
    let datum: Date
    let dc: TransactionType
    let bedrag: Double
    let tegenrekening: String
    let aan: String
    let code: String
    let omschrijving: String
    let omschrijving2: String
    var categorie: String
    var toelichting: String
    let jaar: String
    let datum2: String
    let invoerdatum: String

    
    var datumFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        return formatter.string(from: datum)
    }
    
    var bedragFormatted: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "EUR"
        formatter.locale = Locale(identifier: "nl_NL")
        return formatter.string(from: NSNumber(value: bedrag)) ?? "€ 0,00"
    }
    
    /// Parse datum integer like 20141223 into a Date
    static func parseDate(from intValue: Int) -> Date {
        let year = intValue / 10000
        let month = (intValue % 10000) / 100
        let day = intValue % 100
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return Calendar.current.date(from: components) ?? Date.distantPast
    }
}
