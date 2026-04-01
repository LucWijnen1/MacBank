//
//  ContentView.swift
//  MacBank
//
//  Created by Luc Wijnen on 05/03/2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationSplitView {
            List {
                NavigationLink {
                    HomeView()
                } label: {
                    Label("Home", systemImage: "house.fill")
                }
                
                Divider()

                NavigationLink {
                    TransactionsView(title: "Transacties", preFilterDC: "Alle")
                } label: {
                    Label("Transacties", systemImage: "list.bullet.rectangle.portrait")
                }
                
                NavigationLink {
                    TransactionsView(title: "Inkomsten", preFilterDC: "Inkomst")
                } label: {
                    Label("Inkomsten", systemImage: "eurosign.circle")
                }

                NavigationLink {
                    TransactionsView(title: "Uitgaven", preFilterDC: "Uitgave")
                } label: {
                    Label("Uitgaven", systemImage: "eurosign.circle.fill")
                }
                
                NavigationLink {
                    PivotView(title: "Inkomsten totaal", type: .credit, sortYearsDescending: true, excludedCategories: ["bijstort", "binck stort"])
                } label: {
                    Label("Inkomsten totaal", systemImage: "tablecells")
                }

                NavigationLink {
                    PivotView(title: "Uitgaven totaal", type: .debit, sortYearsDescending: true, excludedCategories: ["Sparen"])
                } label: {
                    Label("Uitgaven totaal", systemImage: "tablecells.fill")
                }

                NavigationLink {
                    ResultView(year: "2025")
                } label: {
                    Label("Resultaat 2025", systemImage: "chart.bar.doc.horizontal.fill")
                }

                Divider()

                NavigationLink {
                    CategoryManagementView()
                } label: {
                    Label("Beheren Categorie", systemImage: "gearshape.2.fill")
                }

                NavigationLink {
                    CategorizationView()
                } label: {
                    Label("Categoriseren", systemImage: "magicmouse.fill")
                }
                
                NavigationLink {
                    ConvertMutationsView()
                } label: {
                    Label("Converteren", systemImage: "arrow.triangle.2.circlepath.doc.on.clipboard")
                }
            }
            .navigationTitle("MacBank")
            .listStyle(.sidebar)
        } detail: {
            HomeView()
        }
    }
}


#Preview {
    ContentView()
        .frame(width: 1100, height: 700)
}
