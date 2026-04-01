//
//  CategoryRule.swift
//  MacBank
//

import Foundation

struct CategoryRule: Identifiable, Codable, Equatable {
    var id = UUID()
    var veld: String
    var waarde: String
    var categorie: String
    
    // For mapping to Excel columns
    enum Field: String, CaseIterable {
        case veld = "veld"
        case waarde = "waarde"
        case categorie = "categorie"
    }
}
