//
//  HomeView.swift
//  MacBank
//

import SwiftUI

struct HomeView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // MARK: - Hero Section
                ZStack(alignment: .bottomLeading) {
                    Image("HeroImage")
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 350)
                        .clipped()
                        .overlay(
                            LinearGradient(
                                gradient: Gradient(colors: [.black.opacity(0.6), .clear]),
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Welkom bij MacBank")
                            .font(.system(size: 42, weight: .bold))
                            .foregroundStyle(.white)
                        
                        Text("Uw persoonlijke financiële dashboard voor overzicht en controle.")
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(40)
                }
                
                VStack(alignment: .leading, spacing: 32) {
                    // MARK: - Quick Actions
                    Text("Snelkoppelingen")
                        .font(.title2.bold())
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 24) {
                        // Section 1: Transactions
                        NavigationLink(destination: TransactionsView(title: "Transacties", preFilterDC: "Alle")) {
                            QuickActionItem(title: "Transacties", icon: "list.bullet.rectangle.portrait", color: .blue)
                        }
                        .buttonStyle(.plain)
                        
                        NavigationLink(destination: TransactionsView(title: "Inkomsten", preFilterDC: "Inkomst")) {
                            QuickActionItem(title: "Inkomsten", icon: "eurosign.circle", color: .green)
                        }
                        .buttonStyle(.plain)
                        
                        NavigationLink(destination: TransactionsView(title: "Uitgaven", preFilterDC: "Uitgave")) {
                            QuickActionItem(title: "Uitgaven", icon: "eurosign.circle.fill", color: .red)
                        }
                        .buttonStyle(.plain)
                        
                        // Section 2: Analysis
                        NavigationLink(destination: PivotView(title: "Inkomsten totaal", type: .credit, sortYearsDescending: true, excludedCategories: ["bijstort", "binck stort"])) {
                            QuickActionItem(title: "Inkomsten Totaal", icon: "tablecells", color: .blue)
                        }
                        .buttonStyle(.plain)
                        
                        NavigationLink(destination: PivotView(title: "Uitgaven totaal", type: .debit, sortYearsDescending: true, excludedCategories: ["Sparen"])) {
                            QuickActionItem(title: "Uitgaven Totaal", icon: "tablecells.fill", color: .red)
                        }
                        .buttonStyle(.plain)
                        
                        NavigationLink(destination: ResultView(year: "2025")) {
                            QuickActionItem(title: "Resultaat 2025", icon: "chart.bar.doc.horizontal.fill", color: .orange)
                        }
                        .buttonStyle(.plain)
                        
                        // Section 3: Management
                        NavigationLink(destination: CategoryManagementView()) {
                            QuickActionItem(title: "Beheer Regels", icon: "gearshape.2.fill", color: .secondary)
                        }
                        .buttonStyle(.plain)
                        
                        NavigationLink(destination: CategorizationView()) {
                            QuickActionItem(title: "Categoriseren", icon: "magicmouse.fill", color: .purple)
                        }
                        .buttonStyle(.plain)
                        
                        NavigationLink(destination: ConvertMutationsView()) {
                            QuickActionItem(title: "Conversie", icon: "arrow.triangle.2.circlepath.doc.on.clipboard", color: .teal)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(40)
            }
        }
        .edgesIgnoringSafeArea(.top)
    }
}


struct QuickActionItem: View {
    let title: String
    let icon: String
    let color: Color
    
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(color.gradient)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            
            Text(title)
                .font(.headline)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(isHovered ? Color.secondary.opacity(0.1) : Color.clear)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }
}

#Preview {
    HomeView()
        .frame(width: 1000, height: 800)
}
