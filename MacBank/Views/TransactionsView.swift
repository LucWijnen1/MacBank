//
//  TransactionsView.swift
//  MacBank
//

import SwiftUI

struct TransactionsView: View {
    var title: String = "Transacties"
    var preFilterDC: String = "Alle"
    
    @Environment(TransactionStore.self) private var store
    @State private var sortOrder = [KeyPathComparator(\Transaction.datum, order: .reverse)]
    @State private var selectedTransactionID: Transaction.ID?
    @State private var isShowingCategoryFilter = false
    @State private var categorySearchText = ""
    @State private var isShowingEditToelichting = false
    @State private var editingToelichtingText = ""
    
    var body: some View {
        @Bindable var store = store
        VStack(spacing: 0) {
            // MARK: - Summary Bar
            summaryBar
            
            Divider()
            
            // MARK: - Transaction Table
            Table(store.pagedTransactions, selection: $selectedTransactionID, sortOrder: $sortOrder) {
                TableColumn("Datum", value: \.datum) { transaction in
                    Text(transaction.datumFormatted)
                        .font(.system(.body, design: .monospaced))
                }
                .width(min: 90, ideal: 100, max: 120)
                
                TableColumn("D/C") { transaction in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(transaction.dc == .credit ? Color.green : Color.red)
                            .frame(width: 8, height: 8)
                        Text(transaction.dc == .credit ? "Inkomst" : "Uitgave")
                            .font(.caption)
                            .foregroundStyle(transaction.dc == .credit ? .green : .red)
                    }
                }
                .width(min: 70, ideal: 80, max: 100)
                
                TableColumn("Bedrag", value: \.bedrag) { transaction in
                    Text(transaction.bedragFormatted)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(transaction.dc == .credit ? .green : .primary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .width(min: 100, ideal: 120, max: 150)
                
                TableColumn("Aan") { transaction in
                    Text(transaction.aan)
                        .lineLimit(1)
                }
                .width(min: 120, ideal: 180, max: 250)
                
                TableColumn("Categorie") { transaction in
                    Text(transaction.categorie)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(categoryColor(transaction.categorie).opacity(0.15))
                        )
                        .foregroundStyle(categoryColor(transaction.categorie))
                        .font(.caption)
                }
                .width(min: 100, ideal: 130, max: 180)
                
                TableColumn("Omschrijving") { transaction in
                    Text(transaction.omschrijving)
                        .lineLimit(1)
                }
                .width(min: 150, ideal: 250)
                
                TableColumn("Omschrijving 2") { transaction in
                    Text(transaction.omschrijving2)
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                }
                .width(min: 150, ideal: 200)
                
                TableColumn("Toelichting") { transaction in
                    Text(transaction.toelichting)
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                }
                .width(min: 150, ideal: 250)
            }
            .onChange(of: sortOrder) { _, newValue in
                if let first = newValue.first {
                    if first.keyPath == \Transaction.datum {
                        store.sortField = .datum
                        store.sortAscending = first.order == .forward
                    } else if first.keyPath == \Transaction.bedrag {
                        store.sortField = .bedrag
                        store.sortAscending = first.order == .forward
                    }
                    store.resetPage()
                }
            }
            
            Divider()
            
            // MARK: - Pagination Bar
            paginationBar
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                if let selectedID = selectedTransactionID,
                   let transaction = store.allTransactions.first(where: { $0.id == selectedID }) {
                    Button {
                        editingToelichtingText = transaction.toelichting
                        isShowingEditToelichting = true
                    } label: {
                        Image(systemName: "pencil")
                            .foregroundStyle(.blue)
                    }
                    .help("Bewerk Toelichting")
                }
                
                filterControls
            }
        }
        .searchable(text: $store.searchText, prompt: "Zoek transacties...")
        .navigationTitle(title)
        .alert("Bewerk Toelichting", isPresented: $isShowingEditToelichting) {
            TextField("Toelichting", text: $editingToelichtingText)
            Button("Annuleren", role: .cancel) { }
            Button("Opslaan") {
                if let selectedID = selectedTransactionID {
                    store.updateToelichting(for: selectedID, toelichting: editingToelichtingText)
                }
            }
        } message: {
            Text("Voer een nieuwe toelichting in.")
        }
        .onChange(of: store.searchText) { _, _ in store.resetPage() }
        .onChange(of: store.selectedYear) { _, _ in store.resetPage() }
        .onChange(of: Array(store.selectedCategories)) { _, _ in store.resetPage() }
        .onChange(of: store.selectedDC) { _, _ in store.resetPage() }
        .onChange(of: preFilterDC) { _, newValue in
            store.selectedDC = newValue
            store.resetPage()
        }
        .onAppear {
            store.selectedDC = preFilterDC
            store.resetPage()
            if store.allTransactions.isEmpty {
                store.loadTransactions()
            }
        }
        .overlay {
            if store.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Transacties laden...")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background.opacity(0.8))
            }
        }
    }
    
    // MARK: - Summary Bar
    
    private var summaryBar: some View {
        HStack(spacing: 24) {
            SummaryCard(
                title: "Transacties",
                value: "\(store.filteredTransactions.count)",
                icon: "list.bullet.rectangle",
                color: .blue
            )
            
            if preFilterDC == "Alle" || preFilterDC == "Inkomst" {
                SummaryCard(
                    title: "Inkomsten",
                    value: store.formatCurrency(store.totalInkomsten),
                    icon: "arrow.down.circle.fill",
                    color: .green
                )
            }
            
            if preFilterDC == "Alle" || preFilterDC == "Uitgave" {
                SummaryCard(
                    title: "Uitgaven",
                    value: store.formatCurrency(store.totalUitgaven),
                    icon: "arrow.up.circle.fill",
                    color: .red
                )
            }
            
            if preFilterDC == "Alle" {
                SummaryCard(
                    title: "Saldo",
                    value: store.formatCurrency(store.saldo),
                    icon: "banknote",
                    color: store.saldo >= 0 ? .green : .red
                )
            }
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.background)
    }
    
    // MARK: - Filter Controls
    
    @ViewBuilder
    private var filterControls: some View {
        @Bindable var store = store
        Picker("Jaar", selection: $store.selectedYear) {
            Text("Jaar").tag("Alle")
            ForEach(store.availableYears.filter { $0 != "Alle" }, id: \.self) { year in
                Text(year).tag(year)
            }
        }
        .frame(width: 100)
        
        Button {
            isShowingCategoryFilter.toggle()
        } label: {
            HStack {
                Text(store.selectedCategories.isEmpty ? "Categorie" : 
                     (store.selectedCategories.count == 1 ? store.selectedCategories.first! : "Geselecteerd (\(store.selectedCategories.count))"))
                if !store.selectedCategories.isEmpty {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 6))
                        .foregroundStyle(.blue)
                }
                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
        .frame(width: 140)
        .popover(isPresented: $isShowingCategoryFilter, arrowEdge: .bottom) {
            VStack(spacing: 0) {
                // Search bar in popover
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Zoek categorie...", text: $categorySearchText)
                        .textFieldStyle(.plain)
                    if !categorySearchText.isEmpty {
                        Button { categorySearchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
                .background(Color.secondary.opacity(0.05))
                
                Divider()
                
                // Categories List
                List {
                    HStack {
                        Button("Alles selecteren") {
                            let cats = store.availableCategories.filter { $0 != "Alle" }
                            store.selectedCategories = Set(cats)
                        }
                        .buttonStyle(.link)
                        
                        Text("|")
                            .foregroundStyle(.secondary.opacity(0.5))
                        
                        Button("Wis selectie") {
                            store.selectedCategories.removeAll()
                        }
                        .buttonStyle(.link)
                        .disabled(store.selectedCategories.isEmpty)
                    }
                    .padding(.bottom, 4)
                    
                    let filteredCats = store.availableCategories
                        .filter { $0 != "Alle" }
                        .filter { categorySearchText.isEmpty || $0.lowercased().contains(categorySearchText.lowercased()) }
                    
                    ForEach(filteredCats, id: \.self) { cat in
                        Toggle(isOn: Binding(
                            get: { store.selectedCategories.contains(cat) },
                            set: { isOn in
                                if isOn {
                                    store.selectedCategories.insert(cat)
                                } else {
                                    store.selectedCategories.remove(cat)
                                }
                            }
                        )) {
                            Text(cat)
                                .font(.body)
                        }
                        .toggleStyle(.checkbox)
                    }
                }
                .frame(minWidth: 250, minHeight: 400)
            }
        }
        
        if preFilterDC == "Alle" {
            Picker("D/C", selection: $store.selectedDC) {
                Text("D/C").tag("Alle")
                Text("Inkomst").tag("Inkomst")
                Text("Uitgave").tag("Uitgave")
            }
            .frame(width: 110)
        }
    }
    
    // MARK: - Pagination Bar
    
    private var paginationBar: some View {
        HStack {
            Text("\(store.filteredTransactions.count) resultaten")
                .font(.caption)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            HStack(spacing: 8) {
                Button {
                    store.previousPage()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(store.currentPage == 0)
                
                Text("Pagina \(store.currentPage + 1) van \(store.totalPages)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 120)
                
                Button {
                    store.nextPage()
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(store.currentPage >= store.totalPages - 1)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(.background)
    }
    
    // MARK: - Helpers
    
    private func categoryColor(_ category: String) -> Color {
        let hash = abs(category.hashValue)
        let colors: [Color] = [
            .blue, .purple, .orange, .teal, .indigo,
            .pink, .mint, .cyan, .brown, .green
        ]
        return colors[hash % colors.count]
    }
}

// MARK: - Summary Card

struct SummaryCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(.callout, design: .rounded, weight: .semibold))
                    .foregroundStyle(.primary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(color.opacity(0.15), lineWidth: 1)
                )
        )
    }
}

#Preview {
    TransactionsView(title: "Transacties", preFilterDC: "Alle")
        .frame(width: 1000, height: 600)
}
