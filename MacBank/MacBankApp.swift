//
//  MacBankApp.swift
//  MacBank
//
//  Created by Luc Wijnen on 05/03/2026.
//

import SwiftUI

@main
struct MacBankApp: App {
    @State private var transactionStore = TransactionStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(transactionStore)
        }
        .defaultSize(width: 1200, height: 750)
    }
}
