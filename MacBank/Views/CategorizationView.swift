//
//  CategorizationView.swift
//  MacBank
//

import SwiftUI

struct CategorizationView: View {
    @Environment(TransactionStore.self) private var transactionStore
    @State private var categoryStore = CategoryStore()
    @State private var isProcessing = false
    @State private var result: TransactionStore.CategorizationResult?
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(spacing: 32) {
            Image(systemName: "magicmouse.fill")
                .font(.system(size: 80))
                .foregroundStyle(.blue.gradient)
                .shadow(radius: 5)
            
            VStack(spacing: 8) {
                Text("Transacties Categoriseren")
                    .font(.largeTitle.bold())
                
                Text("Gebruik de conversieregels om automatisch categorieën toe te wijzen aan je transacties.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 500)
            }
            
            if isProcessing {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Bezig met verwerken...")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            } else if let result = result {
                VStack(spacing: 20) {
                    HStack(spacing: 40) {
                        ResultStatItem(title: "Verwerkt", count: result.processed, icon: "doc.text.magnifyingglass", color: .blue)
                        ResultStatItem(title: "Handmatig Aangepast", count: result.updated, icon: "pencil.and.outline", color: .green)
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.05))
                    .cornerRadius(12)
                    
                    Button("Klaar") {
                        self.result = nil
                    }
                    .buttonStyle(.borderedProminent)
                }
                .transition(.scale.combined(with: .opacity))
            } else {
                Button {
                    startCategorization()
                } label: {
                    Label("Start Proces", systemImage: "play.fill")
                        .font(.headline)
                        .frame(width: 200, height: 44)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            
            if let error = errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.caption)
            }
            
            Spacer()
        }
        .padding(60)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Categoriseren")
        .onAppear {
            categoryStore.loadRules()
        }
    }
    
    private func startCategorization() {
        isProcessing = true
        errorMessage = nil
        
        transactionStore.loadTransactions()
        
        // Wait for transactions to be loaded
        // In a real app, you'd use Combine or async/await patterns properly
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if transactionStore.allTransactions.isEmpty {
                errorMessage = "Geen transacties gevonden om te verwerken."
                isProcessing = false
                return
            }
            
            withAnimation {
                result = transactionStore.applyCategorizationRules(categoryStore.rules)
                isProcessing = false
                transactionStore.loadTransactions()
            }
        }
    }
}

struct ResultStatItem: View {
    let title: String
    let count: Int
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title)
                .foregroundStyle(color)
            
            VStack(spacing: 2) {
                Text("\(count)")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
        .frame(minWidth: 120)
    }
}

#Preview {
    CategorizationView()
}
