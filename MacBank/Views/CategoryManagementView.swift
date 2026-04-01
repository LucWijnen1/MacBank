//
//  CategoryManagementView.swift
//  MacBank
//

import SwiftUI

struct CategoryManagementView: View {
    @State private var store = CategoryStore()
    @State private var showingAddSheet = false
    @State private var ruleToEdit: CategoryRule?
    
    var body: some View {
        VStack(spacing: 0) {
            if store.isLoading && store.rules.isEmpty {
                ProgressView("Laden...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(store.filteredRules) { rule in
                        CategoryRuleRow(rule: rule) {
                            ruleToEdit = rule
                        }
                            .contextMenu {
                                Button("Wijzig") {
                                    ruleToEdit = rule
                                }
                                Button("Verwijder", role: .destructive) {
                                    store.deleteRule(rule)
                                }
                            }
                            .swipeActions {
                                Button("Verwijder", role: .destructive) {
                                    store.deleteRule(rule)
                                }
                                Button("Wijzig") {
                                    ruleToEdit = rule
                                }
                                .tint(.orange)
                            }
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }
        }
        .navigationTitle("Beheren Categorie")
        .searchable(text: $store.searchText, prompt: "Zoek in regels...")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("Toevoegen", systemImage: "plus")
                }
            }
        }


        .sheet(isPresented: $showingAddSheet) {
            CategoryRuleEditView(rule: nil) { newRule in
                store.addRule(newRule)
            }
        }
        .sheet(item: $ruleToEdit) { rule in
            CategoryRuleEditView(rule: rule) { updatedRule in
                store.updateRule(updatedRule)
            }
        }
        .onAppear {
            store.loadRules()
        }
        .overlay {
            if store.isLoading {
                ZStack {
                    Color.black.opacity(0.1)
                    ProgressView()
                }
                .ignoresSafeArea()
            }
        }
    }
}

struct CategoryRuleRow: View {
    let rule: CategoryRule
    var onEdit: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(rule.waarde)
                    .font(.headline)
                Text(rule.veld)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text(rule.categorie)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .foregroundStyle(.blue)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .font(.subheadline)
                
            Button(action: onEdit) {
                Image(systemName: "pencil.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
            }
            .buttonStyle(.borderless)
            .padding(.leading, 8)
        }
        .padding(.vertical, 4)
    }
}

struct CategoryRuleEditView: View {
    @Environment(\.dismiss) var dismiss
    let rule: CategoryRule?
    let onSave: (CategoryRule) -> Void
    
    @State private var veld: String
    @State private var waarde: String
    @State private var categorie: String
    
    init(rule: CategoryRule?, onSave: @escaping (CategoryRule) -> Void) {
        self.rule = rule
        self.onSave = onSave
        _veld = State(initialValue: rule?.veld ?? "toelichting")
        _waarde = State(initialValue: rule?.waarde ?? "")
        _categorie = State(initialValue: rule?.categorie ?? "")
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Regel Details") {
                    Picker("Veld", selection: $veld) {
                        Text("Toelichting").tag("toelichting")
                        Text("Tegenrekening").tag("tegenrekening")
                        Text("Aan").tag("aan")
                        Text("Omschrijving").tag("omschrijving")
                    }
                    
                    TextField("Waarde", text: $waarde)
                    TextField("Categorie", text: $categorie)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(rule == nil ? "Nieuwe Regel" : "Wijzig Regel")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuleer") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Opslaan") {
                        let newRule = CategoryRule(
                            id: rule?.id ?? UUID(),
                            veld: veld,
                            waarde: waarde,
                            categorie: categorie
                        )
                        onSave(newRule)
                        dismiss()
                    }
                    .disabled(waarde.isEmpty || categorie.isEmpty)
                }
            }
        }
        .frame(width: 400, height: 300)
    }
}
