//
//  TransactionStore.swift
//  MacBank
//

import Foundation
import SwiftUI

enum SortField: String, CaseIterable {
    case datum = "Datum"
    case bedrag = "Bedrag"
}

@Observable
class TransactionStore {
    struct PivotRow: Identifiable {
        let id = UUID()
        let category: String
        let totals: [String: Double] // Year: Total
    }
    
    struct YearlyResult {
        var income: Double = 0
        var expenses: Double = 0
        var balance: Double = 0
    }
    
    var allTransactions: [Transaction] = []
    var isLoading = true
    
    // Filters
    var searchText = ""
    var selectedYear: String = "Alle"
    var selectedCategories: Set<String> = []
    var selectedDC: String = "Alle"
    
    // Sorting
    var sortField: SortField = .datum
    var sortAscending = false
    
    // Pagination
    var currentPage = 0
    let pageSize = 50
    
    // MARK: - Computed Properties
    
    var availableYears: [String] {
        let years = Set(allTransactions.map(\.jaar)).sorted().reversed()
        return ["Alle"] + Array(years)
    }
    
    var availableCategories: [String] {
        let cats = Set(allTransactions.map(\.categorie)).sorted()
        return ["Alle"] + cats
    }
    
    var filteredTransactions: [Transaction] {
        var result = allTransactions
        
        // Year filter
        if selectedYear != "Alle" {
            result = result.filter { $0.jaar == selectedYear }
        }
        
        // Category filter
        if !selectedCategories.isEmpty {
            result = result.filter { selectedCategories.contains($0.categorie) }
        }
        
        // DC filter
        if selectedDC != "Alle" {
            if selectedDC == "Inkomst" {
                result = result.filter { $0.dc == .credit }
            } else if selectedDC == "Uitgave" {
                result = result.filter { $0.dc == .debit }
            }
        }
        
        // Search filter
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.aan.lowercased().contains(query) ||
                $0.omschrijving.lowercased().contains(query) ||
                $0.omschrijving2.lowercased().contains(query) ||
                $0.categorie.lowercased().contains(query) ||
                $0.tegenrekening.lowercased().contains(query) ||
                $0.toelichting.lowercased().contains(query) ||
                $0.bedragFormatted.lowercased().contains(query)
            }
        }
        
        // Sorting
        switch sortField {
        case .datum:
            result.sort { sortAscending ? $0.datum < $1.datum : $0.datum > $1.datum }
        case .bedrag:
            result.sort { sortAscending ? $0.bedrag < $1.bedrag : $0.bedrag > $1.bedrag }
        }
        
        return result
    }
    
    var totalPages: Int {
        max(1, Int(ceil(Double(filteredTransactions.count) / Double(pageSize))))
    }
    
    var pagedTransactions: [Transaction] {
        let start = currentPage * pageSize
        let end = min(start + pageSize, filteredTransactions.count)
        guard start < filteredTransactions.count else { return [] }
        return Array(filteredTransactions[start..<end])
    }
    
    func pivotData(for type: TransactionType) -> [PivotRow] {
        let transactions = allTransactions.filter { $0.dc == type }
        
        var categoryMap: [String: [String: Double]] = [:]
        for t in transactions {
            if categoryMap[t.categorie] == nil {
                categoryMap[t.categorie] = [:]
            }
            categoryMap[t.categorie]?[t.jaar, default: 0] += t.bedrag
        }
        
        return categoryMap.keys.sorted().map { cat in
            PivotRow(category: cat, totals: categoryMap[cat] ?? [:])
        }
    }
    
    var totalInkomsten: Double {
        filteredTransactions.filter { $0.dc == .credit }.reduce(0) { $0 + $1.bedrag }
    }
    
    var totalUitgaven: Double {
        filteredTransactions.filter { $0.dc == .debit }.reduce(0) { $0 + $1.bedrag }
    }
    
    var saldo: Double {
        totalInkomsten - totalUitgaven
    }
    
    func resultaat(for year: String) -> YearlyResult {
        let yearTransactions = allTransactions.filter { $0.jaar == year }
        
        // Inkomsten: alle inkomst (C) MINUS (uitgaven 'terugstort')
        // EXCLUSIEF categorieën 'bijstort', 'binck stort' en 'terugstort'
        let excludeIncomes = ["bijstort", "binck stort", "terugstort"]
        let rawIncome = yearTransactions.filter { t in
            t.dc == .credit && !excludeIncomes.contains { ex in 
                ex.caseInsensitiveCompare(t.categorie.trimmingCharacters(in: .whitespaces)) == .orderedSame 
            }
        }.reduce(0) { $0 + $1.bedrag }
        
        let correctionExpenses = yearTransactions.filter { 
            $0.dc == .debit && $0.categorie.caseInsensitiveCompare("terugstort") == .orderedSame 
        }.reduce(0) { $0 + $1.bedrag }
        let income = rawIncome - correctionExpenses
        
        // Uitgaven: alle uitgaven (D) MINUS inkomst categorie 'terugstort'
        // EXCLUSIEF categorie 'sparen'
        let rawExpenses = yearTransactions.filter { t in
            t.dc == .debit && t.categorie.caseInsensitiveCompare("sparen") != .orderedSame
        }.reduce(0) { $0 + $1.bedrag }
        
        let correctionIncome = yearTransactions.filter { 
            $0.dc == .credit && $0.categorie.caseInsensitiveCompare("terugstort") == .orderedSame 
        }.reduce(0) { $0 + $1.bedrag }
        let expenses = rawExpenses - correctionIncome
        
        return YearlyResult(income: income, expenses: expenses, balance: income - expenses)
    }
    
    func incomeBreakdown(for year: String) -> [(category: String, amount: Double)] {
        let yearTransactions = allTransactions.filter { $0.jaar == year }
        let excludeIncomes = ["bijstort", "binck stort", "terugstort"]
        
        var breakdown: [String: Double] = [:]
        
        // Add credit transactions (minus exclusions)
        for t in yearTransactions where t.dc == .credit {
            let cat = t.categorie.trimmingCharacters(in: .whitespaces)
            if !excludeIncomes.contains(where: { $0.caseInsensitiveCompare(cat) == .orderedSame }) {
                breakdown[cat, default: 0] += t.bedrag
            }
        }
        
        // Subtract debit transactions with category 'terugstort' (as a negative income item)
        let correctionExpenses = yearTransactions.filter { 
            $0.dc == .debit && $0.categorie.caseInsensitiveCompare("terugstort") == .orderedSame 
        }
        for t in correctionExpenses {
            // We group these under 'Terugstortingen' or their original category? 
            // The logic says we subtract them from total income.
            // Let's keep the category but negate the amount to show the "net" impact if any, 
            // or just list them as a single item if they represent a general correction.
            // For now, let's keep the category.
            let cat = "Correctie: Terugstort"
            breakdown[cat, default: 0] -= t.bedrag
        }
        
        return breakdown.map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 } // Sort by amount descending
    }
    
    func expenseBreakdown(for year: String) -> [(category: String, amount: Double)] {
        let yearTransactions = allTransactions.filter { $0.jaar == year }
        
        var breakdown: [String: Double] = [:]
        
        // Add debit transactions (minus 'sparen')
        for t in yearTransactions where t.dc == .debit {
            let cat = t.categorie.trimmingCharacters(in: .whitespaces)
            if cat.caseInsensitiveCompare("sparen") != .orderedSame {
                breakdown[cat, default: 0] += t.bedrag
            }
        }
        
        // Subtract credit transactions with category 'terugstort'
        let correctionIncome = yearTransactions.filter { 
            $0.dc == .credit && $0.categorie.caseInsensitiveCompare("terugstort") == .orderedSame 
        }
        for t in correctionIncome {
            let cat = "Correctie: Terugstort"
            breakdown[cat, default: 0] -= t.bedrag
        }
        
        return breakdown.map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 } // Sort by amount descending
    }
    
    // MARK: - Actions
    
    func loadTransactions() {
        isLoading = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let externalPath = "/Users/lucwijnen/Documents/Antigravity/MacBank/MacBank/transacties.xlsx"
            let externalURL = URL(fileURLWithPath: externalPath)
            
            let url: URL
            if FileManager.default.fileExists(atPath: externalPath) {
                url = externalURL
            } else {
                guard let bundleURL = Bundle.main.url(forResource: "transacties", withExtension: "xlsx") else {
                    DispatchQueue.main.async {
                        self?.isLoading = false
                    }
                    return
                }
                url = bundleURL
            }
            
            let transactions = ExcelParser.parseTransactions(from: url)
            
            DispatchQueue.main.async {
                self?.allTransactions = transactions
                self?.isLoading = false
            }
        }
    }
    
    func resetPage() {
        currentPage = 0
    }
    
    func nextPage() {
        if currentPage < totalPages - 1 {
            currentPage += 1
        }
    }
    
    func previousPage() {
        if currentPage > 0 {
            currentPage -= 1
        }
    }
    
    func formatCurrency(_ amount: Double, rounded: Bool = false) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "€"
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        if rounded {
            formatter.maximumFractionDigits = 0
        }
        return formatter.string(from: NSNumber(value: amount)) ?? (rounded ? "€ 0" : "€ 0,00")
    }
    
    // MARK: - Categorization
    
    struct CategorizationResult {
        let processed: Int
        let updated: Int
    }
    
    func applyCategorizationRules(_ rules: [CategoryRule]) -> CategorizationResult {
        var updatedCount = 0
        for i in 0..<allTransactions.count {
            for rule in rules {
                let fieldValue: String
                let ruleVeld = rule.veld.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                switch ruleVeld {
                case "rekening": fieldValue = allTransactions[i].rekening
                case "tegenrekening": fieldValue = allTransactions[i].tegenrekening
                case "aan": fieldValue = allTransactions[i].aan
                case "code": fieldValue = allTransactions[i].code
                case "omschrijving": fieldValue = allTransactions[i].omschrijving
                case "omschrijving2": fieldValue = allTransactions[i].omschrijving2
                case "toelichting": fieldValue = allTransactions[i].toelichting
                default: fieldValue = ""
                }
                
                let ruleWaarde = rule.waarde.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let fieldClean = fieldValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if !ruleWaarde.isEmpty && fieldClean.contains(ruleWaarde) {
                    if allTransactions[i].categorie != rule.categorie {
                        allTransactions[i].categorie = rule.categorie
                        updatedCount += 1
                    }
                    break // Stop at first matching rule
                }
            }
        }
        
        if updatedCount > 0 {
            saveTransactions()
        }
        
        return CategorizationResult(processed: allTransactions.count, updated: updatedCount)
    }

    
    func updateToelichting(for id: Int, toelichting: String) {
        if let index = allTransactions.firstIndex(where: { $0.id == id }) {
            allTransactions[index].toelichting = toelichting
            saveTransactions()
        }
    }

    func saveTransactions() {
        isLoading = true
        let transactionsToSave = allTransactions
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let externalPath = "/Users/lucwijnen/Documents/Antigravity/MacBank/MacBank/transacties.xlsx"
            let bundleURL = Bundle.main.url(forResource: "transacties", withExtension: "xlsx")
            
            // Try to save to external path first
            var url = URL(fileURLWithPath: externalPath)
            if !FileManager.default.fileExists(atPath: externalPath) {
                guard let bURL = bundleURL else {
                    DispatchQueue.main.async { self?.isLoading = false }
                    return
                }
                url = bURL
            }
            
            let success = ExcelParser.saveTransactions(transactionsToSave, to: url)
            DispatchQueue.main.async {
                self?.isLoading = false
                if !success {
                    print("Failed to save transactions to Excel")
                }
            }
        }
    }
}

