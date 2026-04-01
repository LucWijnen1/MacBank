//
//  CategoryStore.swift
//  MacBank
//

import Foundation
import SwiftUI

@Observable
class CategoryStore {
    var rules: [CategoryRule] = []
    var isLoading = false
    var searchText = ""
    
    private let excelURL: URL = {
        let path = "/Users/lucwijnen/Documents/Antigravity/MacBank/tblConversie.xlsx"
        return URL(fileURLWithPath: path)
    }()
    
    var filteredRules: [CategoryRule] {
        if searchText.isEmpty {
            return rules
        }
        let query = searchText.lowercased()
        return rules.filter {
            $0.veld.lowercased().contains(query) ||
            $0.waarde.lowercased().contains(query) ||
            $0.categorie.lowercased().contains(query)
        }
    }
    
    func loadRules() {
        isLoading = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let loadedRules = ExcelParser.parseCategoryRules(from: self.excelURL)
            DispatchQueue.main.async {
                self.rules = loadedRules
                self.isLoading = false
            }
        }
    }
    
    func saveRules() {
        isLoading = true
        let rulesToSave = rules
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let success = ExcelParser.saveCategoryRules(rulesToSave, to: self.excelURL)
            DispatchQueue.main.async {
                self.isLoading = false
                if !success {
                    print("Failed to save rules to Excel")
                }
            }
        }
    }
    
    func addRule(_ rule: CategoryRule) {
        rules.append(rule)
        saveRules()
    }
    
    func updateRule(_ rule: CategoryRule) {
        if let index = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[index] = rule
            saveRules()
        }
    }
    
    func deleteRule(at offsets: IndexSet) {
        rules.remove(atOffsets: offsets)
        saveRules()
    }
    
    func deleteRule(_ rule: CategoryRule) {
        rules.removeAll(where: { $0.id == rule.id })
        saveRules()
    }
}
