//
//  ResultView.swift
//  MacBank
//

import SwiftUI

struct ResultView: View {
    let year: String
    @Environment(TransactionStore.self) private var store
    
    var body: some View {
        VStack(spacing: 40) {
            if store.isLoading {
                ProgressView("Laden...")
                    .scaleEffect(1.5)
            } else {
                let result = store.resultaat(for: year)
                
                Text("Financieel Resultaat \(year)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .padding(.top, 40)
                
                ScrollView {
                    VStack(spacing: 24) {
                        ResultCard(
                            title: "Totaal Inkomsten",
                            amount: result.income,
                            subtitle: "Inkomsten minus 'terugstort' uitgaven",
                            color: .green,
                            icon: "arrow.down.right.circle.fill"
                        )
                        
                        ResultCard(
                            title: "Totaal Uitgaven",
                            amount: result.expenses,
                            subtitle: "Uitgaven minus 'terugstort' inkomsten",
                            color: .red,
                            icon: "arrow.up.left.circle.fill"
                        )
                        
                        Divider()
                            .padding(.horizontal, 40)
                        
                        ResultCard(
                            title: "Resultaat",
                            amount: result.balance,
                            subtitle: "Verschil tussen inkomsten en uitgaven",
                            color: result.balance >= 0 ? .blue : .orange,
                            icon: "equal.circle.fill",
                            isLarge: true
                        )
                        
                        // MARK: - Breakdown Tables
                        VStack(spacing: 32) {
                            BreakdownTable(
                                title: "Specificatie Inkomsten",
                                items: store.incomeBreakdown(for: year),
                                totalLabel: "Totaal Inkomsten",
                                totalAmount: result.income,
                                color: .green
                            )
                            
                            BreakdownTable(
                                title: "Specificatie Uitgaven",
                                items: store.expenseBreakdown(for: year),
                                totalLabel: "Totaal Uitgaven",
                                totalAmount: result.expenses,
                                color: .red
                            )
                        }
                        .padding(.top, 20)
                        .padding(.bottom, 40)
                    }
                    .frame(maxWidth: 600)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            store.loadTransactions()
        }
        .navigationTitle("Resultaat \(year)")
    }
}

struct ResultCard: View {
    let title: String
    let amount: Double
    let subtitle: String
    let color: Color
    let icon: String
    var isLarge: Bool = false
    
    @Environment(TransactionStore.self) private var store
    
    var body: some View {
        HStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: isLarge ? 40 : 30))
                .foregroundStyle(color)
                .frame(width: 60)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary.opacity(0.8))
            }
            
            Spacer()
            
            Text(store.formatCurrency(amount, rounded: true))
                .font(.system(size: isLarge ? 32 : 24, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(NSColor.controlBackgroundColor))
                .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
        )
        .padding(.horizontal, 20)
    }
}

#Preview {
    ResultView(year: "2025")
        .frame(width: 800, height: 600)
}

struct BreakdownTable: View {
    let title: String
    let items: [(category: String, amount: Double)]
    let totalLabel: String
    let totalAmount: Double
    let color: Color
    
    @Environment(TransactionStore.self) private var store
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .padding(.horizontal, 20)
            
            VStack(spacing: 0) {
                ForEach(items, id: \.category) { item in
                    HStack {
                        Text(item.category)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(store.formatCurrency(item.amount, rounded: true))
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(color)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    
                    Divider()
                        .padding(.horizontal, 8)
                }
                
                // Grand Total Row
                HStack {
                    Text(totalLabel)
                        .bold()
                    Spacer()
                    Text(store.formatCurrency(totalAmount, rounded: true))
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(color)
                        .bold()
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(color.opacity(0.08))
            }
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
            )
            .padding(.horizontal, 20)
        }
    }
}
