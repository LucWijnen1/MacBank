//
//  ConvertMutationsView.swift
//  MacBank
//

import SwiftUI

struct ConvertMutationsView: View {
    @Environment(TransactionStore.self) private var store
    @State private var isProcessing = false
    @State private var resultMessage: String?
    @State private var appendResultMessage: String?
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "arrow.triangle.2.circlepath.doc.on.clipboard")
                .font(.system(size: 64))
                .foregroundStyle(.blue)
            
            Text("Converteren mutaties")
                .font(.largeTitle.bold())
            
            Text("Zet het bestand mutaties.csv om naar mutaties.xlsx in de juiste opmaak.")
                .font(.headline)
                .foregroundStyle(.secondary)
            
            if isProcessing {
                ProgressView("Bezig met verwerken...")
            } else {
                HStack(spacing: 16) {
                    Button(action: convert) {
                        Text("Start Conversie")
                            .font(.headline)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.blue)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: appendToTransacties) {
                        Text("Voeg mutaties toe aan transacties")
                            .font(.headline)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.green)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            
            VStack(spacing: 8) {
                if let message = resultMessage {
                    Text(message)
                        .font(.callout)
                        .foregroundStyle(message.contains("Fout") ? .red : .green)
                }
                
                if let appendMessage = appendResultMessage {
                    Text(appendMessage)
                        .font(.callout)
                        .foregroundStyle(appendMessage.contains("Fout") ? .red : .green)
                }
            }
            .padding()
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func convert() {
        isProcessing = true
        resultMessage = nil
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let projectPath = "/Users/lucwijnen/Documents/Antigravity/MacBank/MacBank"
                let csvURL = URL(fileURLWithPath: "\(projectPath)/mutaties.csv")
                let outURL = URL(fileURLWithPath: "\(projectPath)/mutaties.xlsx")
                
                let data = try Data(contentsOf: csvURL)
                guard let csvString = String(data: data, encoding: .isoLatin1) ?? String(data: data, encoding: .utf8) else {
                    throw NSError(domain: "Decoder", code: 1, userInfo: [NSLocalizedDescriptionKey: "Kan CSV bestand niet decoderen."])
                }
                
                let rows = csvString.components(separatedBy: .newlines).filter { !$0.isEmpty }
                
                var maxId = 0
                let transactiesURL = URL(fileURLWithPath: "\(projectPath)/transacties.xlsx")
                if FileManager.default.fileExists(atPath: transactiesURL.path) {
                    let existing = ExcelParser.parseTransactions(from: transactiesURL)
                    if let max = existing.map({ $0.id }).max() {
                        maxId = max
                    }
                }
                
                var newTransactions: [Transaction] = []
                
                for (index, row) in rows.enumerated() {
                    var cleanRow = row
                    if cleanRow.hasSuffix("\r") { cleanRow.removeLast() }
                    if cleanRow.hasPrefix("\"") { cleanRow.removeFirst() }
                    if cleanRow.hasSuffix("\"") { cleanRow.removeLast() }
                    let fields = cleanRow.components(separatedBy: "\",\"")
                    
                    if fields.isEmpty { continue }
                    
                    if index == 0 && (fields[0].lowercased().contains("iban") || (fields.count > 4 && fields[4].lowercased().contains("datum"))) {
                        continue
                    }
                    
                    let id = maxId + 1 + newTransactions.count
                    let rekening = fields.count > 0 ? fields[0] : ""
                    let datumStr = fields.count > 4 ? fields[4] : ""
                    
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd"
                    let datum = formatter.date(from: datumStr) ?? Date()
                    let jaar = datumStr.count >= 4 ? String(datumStr.prefix(4)) : ""
                    
                    let bedragStr = fields.count > 6 ? fields[6].replacingOccurrences(of: ",", with: ".") : "0"
                    let bedragVal = Double(bedragStr) ?? 0.0
                    let dc: TransactionType = bedragVal > 0 ? .credit : .debit
                    let bedrag = abs(bedragVal)
                    
                    let tegenrekening = fields.count > 8 ? fields[8] : ""
                    let aan = fields.count > 9 ? fields[9] : ""
                    let code = fields.count > 13 ? fields[13] : ""
                    let omschrijving = fields.count > 19 ? fields[19] : ""
                    let omschrijving2 = fields.count > 20 ? fields[20] : ""
                    
                    let t = Transaction(
                        id: id,
                        rekening: rekening,
                        datum: datum,
                        dc: dc,
                        bedrag: bedrag,
                        tegenrekening: tegenrekening,
                        aan: aan,
                        code: code,
                        omschrijving: omschrijving,
                        omschrijving2: omschrijving2,
                        categorie: "",
                        toelichting: "",
                        jaar: jaar,
                        datum2: "",
                        invoerdatum: ""
                    )
                    
                    newTransactions.append(t)
                }
                
                var copyErrorStr = ""
                // Kopieer de transacties layout als een dummy-template voor XLSX zips.
                do { try FileManager.default.removeItem(at: outURL) } catch { copyErrorStr += "rm:\(error.localizedDescription)|" }
                do { try FileManager.default.copyItem(at: transactiesURL, to: outURL) } catch { copyErrorStr += "cp:\(error.localizedDescription)|" }
                
                let success = ExcelParser.saveTransactions(newTransactions, to: outURL)
                
                DispatchQueue.main.async {
                    self.isProcessing = false
                    if success {
                        self.resultMessage = "Succesvol \(newTransactions.count) regels omgezet naar mutaties.xlsx."
                    } else {
                        self.resultMessage = "Fout bij het opslaan van \(newTransactions.count) mutaties. (Copy error: \(copyErrorStr))"
                    }
                }
                
            } catch {
                DispatchQueue.main.async {
                    self.isProcessing = false
                    self.resultMessage = "Fout: \(error.localizedDescription)"
                }
            }
        }
    }
    
    private func appendToTransacties() {
        isProcessing = true
        appendResultMessage = nil
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let projectPath = "/Users/lucwijnen/Documents/Antigravity/MacBank/MacBank"
                let csvURL = URL(fileURLWithPath: "\(projectPath)/mutaties.csv")
                
                let data = try Data(contentsOf: csvURL)
                guard let csvString = String(data: data, encoding: .isoLatin1) ?? String(data: data, encoding: .utf8) else {
                    throw NSError(domain: "Decoder", code: 1, userInfo: [NSLocalizedDescriptionKey: "Kan CSV bestand niet decoderen."])
                }
                
                let rows = csvString.components(separatedBy: .newlines).filter { !$0.isEmpty }
                
                var existingTransactions: [Transaction] = []
                let transactiesURL = URL(fileURLWithPath: "\(projectPath)/transacties.xlsx")
                if FileManager.default.fileExists(atPath: transactiesURL.path) {
                    existingTransactions = ExcelParser.parseTransactions(from: transactiesURL)
                } else {
                    throw NSError(domain: "File", code: 2, userInfo: [NSLocalizedDescriptionKey: "transacties.xlsx is niet gevonden."])
                }
                
                let maxId = existingTransactions.map({ $0.id }).max() ?? 0
                var newTransactions: [Transaction] = []
                
                for (index, row) in rows.enumerated() {
                    var cleanRow = row
                    if cleanRow.hasSuffix("\r") { cleanRow.removeLast() }
                    if cleanRow.hasPrefix("\"") { cleanRow.removeFirst() }
                    if cleanRow.hasSuffix("\"") { cleanRow.removeLast() }
                    let fields = cleanRow.components(separatedBy: "\",\"")
                    
                    if fields.isEmpty { continue }
                    
                    if index == 0 && (fields[0].lowercased().contains("iban") || (fields.count > 4 && fields[4].lowercased().contains("datum"))) {
                        continue
                    }
                    
                    let id = maxId + 1 + newTransactions.count
                    let rekening = fields.count > 0 ? fields[0] : ""
                    let datumStr = fields.count > 4 ? fields[4] : ""
                    
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd"
                    let datum = formatter.date(from: datumStr) ?? Date()
                    let jaar = datumStr.count >= 4 ? String(datumStr.prefix(4)) : ""
                    
                    let bedragStr = fields.count > 6 ? fields[6].replacingOccurrences(of: ",", with: ".") : "0"
                    let bedragVal = Double(bedragStr) ?? 0.0
                    let dc: TransactionType = bedragVal > 0 ? .credit : .debit
                    let bedrag = abs(bedragVal)
                    
                    let tegenrekening = fields.count > 8 ? fields[8] : ""
                    let aan = fields.count > 9 ? fields[9] : ""
                    let code = fields.count > 13 ? fields[13] : ""
                    let omschrijving = fields.count > 19 ? fields[19] : ""
                    let omschrijving2 = fields.count > 20 ? fields[20] : ""
                    
                    let t = Transaction(
                        id: id,
                        rekening: rekening,
                        datum: datum,
                        dc: dc,
                        bedrag: bedrag,
                        tegenrekening: tegenrekening,
                        aan: aan,
                        code: code,
                        omschrijving: omschrijving,
                        omschrijving2: omschrijving2,
                        categorie: "",
                        toelichting: "",
                        jaar: jaar,
                        datum2: "",
                        invoerdatum: ""
                    )
                    
                    newTransactions.append(t)
                }
                
                guard !newTransactions.isEmpty else {
                    DispatchQueue.main.async {
                        self.isProcessing = false
                        self.appendResultMessage = "Geen regels om toe te voegen."
                    }
                    return
                }
                
                existingTransactions.append(contentsOf: newTransactions)
                
                let success = ExcelParser.saveTransactions(existingTransactions, to: transactiesURL)
                
                DispatchQueue.main.async {
                    self.isProcessing = false
                    if success {
                        self.appendResultMessage = "Succesvol \(newTransactions.count) regels toegevoegd! Er zijn nu in totaal \(existingTransactions.count) regels in transacties.xlsx."
                        self.store.loadTransactions()
                    } else {
                        self.appendResultMessage = "Fout bij het opslaan aan transacties.xlsx!"
                    }
                }
                
            } catch {
                DispatchQueue.main.async {
                    self.isProcessing = false
                    self.appendResultMessage = "Fout: \(error.localizedDescription)"
                }
            }
        }
    }
}

#Preview {
    ConvertMutationsView()
}
