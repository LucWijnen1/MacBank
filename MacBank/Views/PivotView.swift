//
//  PivotView.swift
//  MacBank
//

import SwiftUI

struct PivotView: View {
    let title: String
    let type: TransactionType
    let sortYearsDescending: Bool
    var excludedCategories: [String] = []
    
    @Environment(TransactionStore.self) private var store
    
    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            VStack(alignment: .leading, spacing: 0) {
                if store.isLoading {
                    ProgressView("Laden...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    pivotTable
                }
            }
            .padding()
        }
        .navigationTitle(title)
        .onAppear {
            store.loadTransactions()
        }
    }
    
    private var pivotTable: some View {
        let yearsSet = Set(store.allTransactions.filter { $0.dc == type }.map(\.jaar))
        let years = sortYearsDescending ? yearsSet.sorted(by: >) : yearsSet.sorted()
        let pivotData = store.pivotData(for: type).filter { row in
            let cat = row.category.trimmingCharacters(in: .whitespaces)
            return !excludedCategories.contains { excluded in
                excluded.caseInsensitiveCompare(cat) == .orderedSame
            }
        }
        
        return VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 0) {
                Text("Categorie")
                    .bold()
                    .frame(width: 200, alignment: .leading)
                    .padding(8)
                    .border(Color.secondary.opacity(0.2))
                
                ForEach(years, id: \.self) { year in
                    Text(year)
                        .bold()
                        .frame(width: 100, alignment: .trailing)
                        .padding(8)
                        .border(Color.secondary.opacity(0.2))
                }
                
                Text("Totaal")
                    .bold()
                    .frame(width: 120, alignment: .trailing)
                    .padding(8)
                    .border(Color.secondary.opacity(0.2))
            }
            .background(Color.secondary.opacity(0.1))
            
            // Rows
            ForEach(pivotData) { row in
                HStack(spacing: 0) {
                    Text(row.category)
                        .frame(width: 200, alignment: .leading)
                        .padding(8)
                        .border(Color.secondary.opacity(0.1))
                    
                    ForEach(years, id: \.self) { year in
                        let amount = row.totals[year] ?? 0
                        Text(amount == 0 ? "-" : store.formatCurrency(amount, rounded: true))
                            .font(.system(.body, design: .monospaced))
                            .frame(width: 100, alignment: .trailing)
                            .padding(8)
                            .border(Color.secondary.opacity(0.1))
                            .foregroundStyle(amount > 0 ? .primary : .secondary)
                    }
                    
                    let rowTotal = row.totals.values.reduce(0, +)
                    Text(store.formatCurrency(rowTotal, rounded: true))
                        .bold()
                        .frame(width: 120, alignment: .trailing)
                        .padding(8)
                        .border(Color.secondary.opacity(0.1))
                        .background(type == .credit ? Color.green.opacity(0.05) : Color.red.opacity(0.05))
                }
            }
            
            // Footer (Grand totals)
            HStack(spacing: 0) {
                Text("Totaal")
                    .bold()
                    .frame(width: 200, alignment: .leading)
                    .padding(8)
                    .border(Color.secondary.opacity(0.2))
                
                ForEach(years, id: \.self) { year in
                    let yearTotal = pivotData.reduce(0) { $0 + ($1.totals[year] ?? 0) }
                    Text(store.formatCurrency(yearTotal, rounded: true))
                        .bold()
                        .frame(width: 100, alignment: .trailing)
                        .padding(8)
                        .border(Color.secondary.opacity(0.2))
                }
                
                let grandTotal = pivotData.reduce(0) { $0 + $1.totals.values.reduce(0, +) }
                Text(store.formatCurrency(grandTotal, rounded: true))
                    .bold()
                    .frame(width: 120, alignment: .trailing)
                    .padding(8)
                    .border(Color.secondary.opacity(0.2))
            }
            .background(Color.secondary.opacity(0.1))
        }
    }
}
