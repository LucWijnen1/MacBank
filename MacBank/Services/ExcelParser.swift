//
//  ExcelParser.swift
//  MacBank
//
//  Parses .xlsx files using pure Foundation (no external dependencies, sandbox-safe).
//  xlsx is a ZIP archive containing XML files.
//

import Foundation
import Compression

// MARK: - Excel Parser

class ExcelParser {
    
    /// Parse transactions from an xlsx file at the given URL
    static func parseTransactions(from url: URL) -> [Transaction] {
        guard let zipEntries = MiniZip.readEntries(from: url) else {
            print("Failed to open xlsx archive at \(url.path)")
            return []
        }
        
        // 1. Parse shared strings
        var sharedStrings: [String] = []
        if let ssData = zipEntries["xl/sharedStrings.xml"] {
            let parser = SharedStringsParser(data: ssData)
            sharedStrings = parser.parse()
        }
        
        // 2. Parse sheet data
        var rows: [[String]] = []
        if let sheetData = zipEntries["xl/worksheets/sheet1.xml"] {
            let parser = SheetParser(data: sheetData, sharedStrings: sharedStrings)
            rows = parser.parse()
        }
        
        // 3. Convert to Transaction objects (skip header row)
        var transactions: [Transaction] = []
        transactions.reserveCapacity(rows.count)
        
        for row in rows.dropFirst() {
            guard row.count >= 14 else { continue }
            
            let id = Int(Double(row[0]) ?? 0)
            let rekening = row[1]
            let datumInt = Int(Double(row[2]) ?? 0)
            let datum = Transaction.parseDate(from: datumInt)
            let dc: TransactionType = row[3] == "C" ? .credit : .debit
            let bedrag = Double(row[4]) ?? 0.0
            let tegenrekening = row[5]
            let aan = row[6]
            // row[7] = datum2 (skip)
            let code = row[8]
            let omschrijving = row[9]
            let omschrijving2 = row.count > 10 ? row[10] : ""
            let categorie = row.count > 11 ? row[11] : ""
            let toelichting = row.count > 12 ? row[12] : ""
            let jaar = row.count > 13 ? row[13] : ""
            let datum2 = row.count > 7 ? row[7] : ""
            let invoerdatum = row.count > 14 ? row[14] : ""
            
            let transaction = Transaction(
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
                categorie: categorie,
                toelichting: toelichting,
                jaar: jaar,
                datum2: datum2,
                invoerdatum: invoerdatum
            )
            transactions.append(transaction)
        }
        
        return transactions
    }
    
    /// Parse category rules from tblConversie.xlsx
    static func parseCategoryRules(from url: URL) -> [CategoryRule] {
        guard let zipEntries = MiniZip.readEntries(from: url) else {
            return []
        }
        
        // This file might not have shared strings (uses inlineStr)
        var sharedStrings: [String] = []
        if let ssData = zipEntries["xl/sharedStrings.xml"] {
            let parser = SharedStringsParser(data: ssData)
            sharedStrings = parser.parse()
        }
        
        var rows: [[String]] = []
        if let sheetData = zipEntries["xl/worksheets/sheet1.xml"] {
            let parser = SheetParser(data: sheetData, sharedStrings: sharedStrings)
            rows = parser.parse()
        }
        
        var rules: [CategoryRule] = []
        for row in rows.dropFirst() {
            guard row.count >= 3 else { continue }
            let rule = CategoryRule(
                veld: row[0],
                waarde: row[1],
                categorie: row[2]
            )
            rules.append(rule)
        }
        return rules
    }
    
    /// Save category rules to tblConversie.xlsx
    /// NOTE: To keep it pure Swift and sandbox-safe without a full ZIP encoder,
    /// we use a simplified approach: we only update sheet1.xml and then re-zip.
    static func saveCategoryRules(_ rules: [CategoryRule], to url: URL) -> Bool {
        // Generating a valid XLSX from scratch is complex.
        // A better approach for this project might be to use a simple XML structure
        // and let the OS handle zipping if possible, OR use a more robust writer.
        // For now, I'll create a helper to generate sheet1.xml safely.
        
        let sheetHeader = """
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<sheetData>
"""
        let sheetFooter = "</sheetData></worksheet>"
        
        var rowsXml = "<row r=\"1\"><c r=\"A1\" t=\"inlineStr\"><is><t>veld</t></is></c><c r=\"B1\" t=\"inlineStr\"><is><t>waarde</t></is></c><c r=\"C1\" t=\"inlineStr\"><is><t>categorie</t></is></c></row>"
        
        for (index, rule) in rules.enumerated() {
            let r = index + 2
            rowsXml += "<row r=\"\(r)\">"
            rowsXml += "<c r=\"A\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(rule.veld))</t></is></c>"
            rowsXml += "<c r=\"B\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(rule.waarde))</t></is></c>"
            rowsXml += "<c r=\"C\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(rule.categorie))</t></is></c>"
            rowsXml += "</row>"
        }
        
        let fullSheetXml = sheetHeader + rowsXml + sheetFooter
        
        // Since we can't easily "update" a ZIP entry without a full ZIP lib,
        // and we want to remain dependency-free, we'll try a different approach:
        // We'll write the data as a CSV if the user allows, OR we use a shell command to re-zip.
        // Given this is a Mac app, we can use `/usr/bin/zip`.
        
        return saveUsingShellZip(xml: fullSheetXml, to: url)
    }
    
    private static func escapeXml(_ string: String) -> String {
        return string.replacingOccurrences(of: "&", with: "&amp;")
                     .replacingOccurrences(of: "<", with: "&lt;")
                     .replacingOccurrences(of: ">", with: "&gt;")
                     .replacingOccurrences(of: "\"", with: "&quot;")
                     .replacingOccurrences(of: "'", with: "&apos;")
    }
    
    
    /// Save transactions to MacBank/transacties.xlsx
    static func saveTransactions(_ transactions: [Transaction], to url: URL) -> Bool {
        let sheetHeader = """
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:x14ac="http://schemas.microsoft.com/office/spreadsheetml/2009/9/ac">
<sheetData>
"""
        let sheetFooter = "</sheetData></worksheet>"
        
        // Header row (ID, rekening, datum, dc, bedrag, tegenrekening, aan, datum2, code, omschrijving, omschrijving2, categorie, toelichting, jaar, invoerdatum)
        var rowsXml = "<row r=\"1\"><c r=\"A1\" t=\"inlineStr\"><is><t>Id</t></is></c><c r=\"B1\" t=\"inlineStr\"><is><t>rekening</t></is></c><c r=\"C1\" t=\"inlineStr\"><is><t>datum</t></is></c><c r=\"D1\" t=\"inlineStr\"><is><t>dc</t></is></c><c r=\"E1\" t=\"inlineStr\"><is><t>bedrag</t></is></c><c r=\"F1\" t=\"inlineStr\"><is><t>tegenrekening</t></is></c><c r=\"G1\" t=\"inlineStr\"><is><t>aan</t></is></c><c r=\"H1\" t=\"inlineStr\"><is><t>datum2</t></is></c><c r=\"I1\" t=\"inlineStr\"><is><t>code</t></is></c><c r=\"J1\" t=\"inlineStr\"><is><t>omschrijving</t></is></c><c r=\"K1\" t=\"inlineStr\"><is><t>omschrijving2</t></is></c><c r=\"L1\" t=\"inlineStr\"><is><t>categorie</t></is></c><c r=\"M1\" t=\"inlineStr\"><is><t>toelichting</t></is></c><c r=\"N1\" t=\"inlineStr\"><is><t>jaar</t></is></c><c r=\"O1\" t=\"inlineStr\"><is><t>invoerdatum</t></is></c></row>"
        
        for (index, t) in transactions.enumerated() {
            let r = index + 2
            // Excel dates are often numeric (days since 1900), but we'll try to preserve the original format if we can.
            // Since we parse it into a date, we need to convert it back to YYYYMMDD style for the XLSX.
            let datumInt = Int(Calendar.current.component(.year, from: t.datum)) * 10000 + 
                           Int(Calendar.current.component(.month, from: t.datum)) * 100 + 
                           Int(Calendar.current.component(.day, from: t.datum))
            
            rowsXml += "<row r=\"\(r)\">"
            rowsXml += "<c r=\"A\(r)\"><v>\(t.id)</v></c>"
            rowsXml += "<c r=\"B\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.rekening))</t></is></c>"
            rowsXml += "<c r=\"C\(r)\"><v>\(datumInt)</v></c>"
            rowsXml += "<c r=\"D\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.dc.rawValue))</t></is></c>"
            rowsXml += "<c r=\"E\(r)\"><v>\(t.bedrag)</v></c>"
            rowsXml += "<c r=\"F\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.tegenrekening))</t></is></c>"
            rowsXml += "<c r=\"G\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.aan))</t></is></c>"
            rowsXml += "<c r=\"H\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.datum2))</t></is></c>"
            rowsXml += "<c r=\"I\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.code))</t></is></c>"
            rowsXml += "<c r=\"J\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.omschrijving))</t></is></c>"
            rowsXml += "<c r=\"K\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.omschrijving2))</t></is></c>"
            rowsXml += "<c r=\"L\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.categorie))</t></is></c>"
            rowsXml += "<c r=\"M\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.toelichting))</t></is></c>"
            rowsXml += "<c r=\"N\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.jaar))</t></is></c>"
            rowsXml += "<c r=\"O\(r)\" t=\"inlineStr\"><is><t>\(escapeXml(t.invoerdatum))</t></is></c>"
            rowsXml += "</row>"
        }
        
        let fullSheetXml = sheetHeader + rowsXml + sheetFooter
        return saveUsingShellZip(xml: fullSheetXml, to: url)
    }
    
    private static func saveUsingShellZip(xml: String, to url: URL) -> Bool {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        
        let localZipPath = tempDir.appendingPathComponent("temp.xlsx")
        try? FileManager.default.copyItem(at: url, to: localZipPath)
        
        let extractDir = tempDir.appendingPathComponent("extract")
        try? FileManager.default.createDirectory(at: extractDir, withIntermediateDirectories: true)
        
        // 1. Unzip existing file to temp
        let unzipProcess = Process()
        unzipProcess.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        unzipProcess.arguments = [localZipPath.path, "-d", extractDir.path]
        try? unzipProcess.run()
        unzipProcess.waitUntilExit()
        
        // 2. Overwrite sheet1.xml
        let sheetPath = extractDir.appendingPathComponent("xl/worksheets/sheet1.xml")
        try? xml.data(using: .utf8)?.write(to: sheetPath)
        
        // 3. Re-zip
        let zipProcess = Process()
        zipProcess.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        zipProcess.currentDirectoryURL = extractDir
        zipProcess.arguments = ["-r", localZipPath.path, "."]
        try? zipProcess.run()
        zipProcess.waitUntilExit()
        
        // 4. Copy back via FileManager (which has Sandbox App privileges)
        var success = zipProcess.terminationStatus == 0
        if success {
            do {
                try FileManager.default.removeItem(at: url)
                try FileManager.default.copyItem(at: localZipPath, to: url)
            } catch {
                print("Failed to replace original file via FileManager: \(error)")
                success = false
            }
        }
        
        // Cleanup
        try? FileManager.default.removeItem(at: tempDir)
        
        return success
    }
}

// MARK: - MiniZip: Pure-Swift ZIP Reader (sandbox-safe)

private enum MiniZip {
    
    /// Read all entries from a ZIP file, returning a dictionary of [filename: Data]
    static func readEntries(from url: URL) -> [String: Data]? {
        guard let fileData = try? Data(contentsOf: url) else { return nil }
        
        var entries: [String: Data] = [:]
        
        // Find End of Central Directory record (EOCD)
        guard let eocdOffset = findEOCD(in: fileData) else {
            print("Could not find EOCD in ZIP")
            return nil
        }
        
        let eocd = fileData.advanced(by: eocdOffset)
        
        // Parse EOCD
        let centralDirOffset = readUInt32(from: eocd, at: 16)
        let entryCount = readUInt16(from: eocd, at: 10)
        
        // Parse Central Directory
        var offset = Int(centralDirOffset)
        for _ in 0..<entryCount {
            guard offset + 46 <= fileData.count else { break }
            
            let entry = fileData.advanced(by: offset)
            
            // Verify central directory signature: 0x02014b50
            let sig = readUInt32(from: entry, at: 0)
            guard sig == 0x02014b50 else { break }
            
            let compressedSize = Int(readUInt32(from: entry, at: 20))
            let uncompressedSize = Int(readUInt32(from: entry, at: 24))
            let fileNameLength = Int(readUInt16(from: entry, at: 28))
            let extraFieldLength = Int(readUInt16(from: entry, at: 30))
            let commentLength = Int(readUInt16(from: entry, at: 32))
            let localHeaderOffset = Int(readUInt32(from: entry, at: 42))
            let compressionMethod = readUInt16(from: entry, at: 10)
            
            // Read filename
            let fileNameStart = offset + 46
            let fileNameEnd = fileNameStart + fileNameLength
            guard fileNameEnd <= fileData.count else { break }
            let fileName = String(data: fileData[fileNameStart..<fileNameEnd], encoding: .utf8) ?? ""
            
            // Read file data from local file header
            if !fileName.hasSuffix("/") && uncompressedSize > 0 {
                let localEntry = fileData.advanced(by: localHeaderOffset)
                let localSig = readUInt32(from: localEntry, at: 0)
                guard localSig == 0x04034b50 else {
                    offset += 46 + fileNameLength + extraFieldLength + commentLength
                    continue
                }
                
                let localFileNameLen = Int(readUInt16(from: localEntry, at: 26))
                let localExtraLen = Int(readUInt16(from: localEntry, at: 28))
                let dataStart = localHeaderOffset + 30 + localFileNameLen + localExtraLen
                let dataEnd = dataStart + compressedSize
                
                guard dataEnd <= fileData.count else {
                    offset += 46 + fileNameLength + extraFieldLength + commentLength
                    continue
                }
                
                let compressedData = fileData[dataStart..<dataEnd]
                
                if compressionMethod == 0 {
                    // Stored (no compression)
                    entries[fileName] = Data(compressedData)
                } else if compressionMethod == 8 {
                    // Deflate
                    if let decompressed = decompress(Data(compressedData), expectedSize: uncompressedSize) {
                        entries[fileName] = decompressed
                    }
                }
            }
            
            offset += 46 + fileNameLength + extraFieldLength + commentLength
        }
        
        return entries
    }
    
    // MARK: - ZIP helpers
    
    private static func findEOCD(in data: Data) -> Int? {
        // EOCD signature: 0x06054b50
        let signature: [UInt8] = [0x50, 0x4B, 0x05, 0x06]
        let minOffset = max(0, data.count - 65557) // max comment size + EOCD size
        
        for i in stride(from: data.count - 22, through: minOffset, by: -1) {
            if data[i] == signature[0] &&
               data[i+1] == signature[1] &&
               data[i+2] == signature[2] &&
               data[i+3] == signature[3] {
                return i
            }
        }
        return nil
    }
    
    private static func readUInt16(from data: Data, at offset: Int) -> UInt16 {
        let start = data.startIndex + offset
        return UInt16(data[start]) | UInt16(data[start + 1]) << 8
    }
    
    private static func readUInt32(from data: Data, at offset: Int) -> UInt32 {
        let start = data.startIndex + offset
        return UInt32(data[start]) |
               UInt32(data[start + 1]) << 8 |
               UInt32(data[start + 2]) << 16 |
               UInt32(data[start + 3]) << 24
    }
    
    private static func decompress(_ data: Data, expectedSize: Int) -> Data? {
        // Use Compression framework for raw DEFLATE
        let outputBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: expectedSize)
        defer { outputBuffer.deallocate() }
        
        let decompressedSize = data.withUnsafeBytes { (inputPtr: UnsafeRawBufferPointer) -> Int in
            guard let baseAddress = inputPtr.baseAddress else { return 0 }
            return compression_decode_buffer(
                outputBuffer,
                expectedSize,
                baseAddress.assumingMemoryBound(to: UInt8.self),
                data.count,
                nil,
                COMPRESSION_ZLIB
            )
        }
        
        guard decompressedSize > 0 else { return nil }
        return Data(bytes: outputBuffer, count: decompressedSize)
    }
}

// MARK: - Shared Strings XML Parser

private class SharedStringsParser: NSObject, XMLParserDelegate {
    private let data: Data
    private var strings: [String] = []
    private var currentString = ""
    private var insideT = false
    private var insideSI = false
    
    init(data: Data) {
        self.data = data
    }
    
    func parse() -> [String] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.parse()
        return strings
    }
    
    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        if elementName == "si" {
            insideSI = true
            currentString = ""
        } else if elementName == "t" && insideSI {
            insideT = true
        }
    }
    
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if insideT {
            currentString += string
        }
    }
    
    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "t" {
            insideT = false
        } else if elementName == "si" {
            strings.append(currentString)
            insideSI = false
        }
    }
}

// MARK: - Sheet XML Parser

private class SheetParser: NSObject, XMLParserDelegate {
    private let data: Data
    private let sharedStrings: [String]
    private var rows: [[String]] = []
    private var currentRow: [CellData] = []
    private var currentCellRef = ""
    private var currentCellType = ""
    private var currentValue = ""
    private var insideV = false
    private var insideRow = false
    
    private struct CellData {
        let column: Int
        let value: String
    }
    
    init(data: Data, sharedStrings: [String]) {
        self.data = data
        self.sharedStrings = sharedStrings
    }
    
    func parse() -> [[String]] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.parse()
        return rows
    }
    
    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        if elementName == "row" {
            insideRow = true
            currentRow = []
        } else if elementName == "c" && insideRow {
            currentCellRef = attributeDict["r"] ?? ""
            currentCellType = attributeDict["t"] ?? ""
            currentValue = ""
        } else if elementName == "is" {
            // Start of inline string
        } else if elementName == "v" || elementName == "t" {
            insideV = true
            currentValue = ""
        }
    }
    
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if insideV {
            currentValue += string
        }
    }
    
    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "v" || elementName == "t" {
            insideV = false
        } else if elementName == "c" && insideRow {
            var value = currentValue
            
            // If type is "s", look up in shared strings
            if currentCellType == "s" {
                if let index = Int(currentValue), index < sharedStrings.count {
                    value = sharedStrings[index]
                }
            }
            
            let colIndex = columnIndex(from: currentCellRef)
            currentRow.append(CellData(column: colIndex, value: value))
        } else if elementName == "row" {
            insideRow = false
            
            // Convert sparse cells to a dense array
            let maxCol = currentRow.map(\.column).max() ?? 0
            var denseRow = [String](repeating: "", count: maxCol + 1)
            for cell in currentRow {
                denseRow[cell.column] = cell.value
            }
            rows.append(denseRow)
        }
    }
    
    /// Convert Excel column reference like "A1" -> 0, "B1" -> 1, "AA1" -> 26
    private func columnIndex(from cellRef: String) -> Int {
        let letters = cellRef.prefix(while: { $0.isLetter })
        var index = 0
        for char in letters {
            index = index * 26 + Int(char.asciiValue! - Character("A").asciiValue!) + 1
        }
        return index - 1
    }
}
