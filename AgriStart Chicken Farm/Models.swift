import Foundation
import SwiftData

enum FinanceKind: String, Codable, CaseIterable {
    case expense
    case income
}

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case feed = "Feed"
    case equipment = "Equipment"
    case logistics = "Logistics"
    case taxes = "Taxes & Fees"
    case veterinary = "Veterinary"

    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .feed: "🌾"
        case .equipment: "🔧"
        case .logistics: "🚚"
        case .taxes: "🧾"
        case .veterinary: "🩺"
        }
    }
}

enum IncomeCategory: String, Codable, CaseIterable, Identifiable {
    case meat = "Meat"
    case eggs = "Eggs"
    case vegetables = "Vegetables"
    case dairy = "Dairy"
    case other = "Other"

    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .meat: "🍗"
        case .eggs: "🥚"
        case .vegetables: "🥦"
        case .dairy: "🥛"
        case .other: "📦"
        }
    }
}

@Model
final class FinanceEntry {
    var id: UUID
    var kindRaw: String
    var name: String
    var amount: Double
    var quantity: String
    var category: String
    var counterparty: String
    var notes: String
    var date: Date
    var taxReserveAmount: Double

    init(
        kind: FinanceKind,
        name: String,
        amount: Double,
        quantity: String = "",
        category: String,
        counterparty: String = "",
        notes: String = "",
        date: Date = .now,
        taxReserveAmount: Double = 0
    ) {
        id = UUID()
        kindRaw = kind.rawValue
        self.name = name
        self.amount = amount
        self.quantity = quantity
        self.category = category
        self.counterparty = counterparty
        self.notes = notes
        self.date = date
        self.taxReserveAmount = taxReserveAmount
    }

    var kind: FinanceKind { FinanceKind(rawValue: kindRaw) ?? .expense }
}

enum FarmDocumentType: String, Codable, CaseIterable, Identifiable {
    case contract = "Contract"
    case license = "License"
    case certificate = "Certificate"
    case taxRecord = "Tax Record"
    case veterinary = "Veterinary Document"

    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .contract: "📄"
        case .license: "📋"
        case .certificate: "🏆"
        case .taxRecord: "📊"
        case .veterinary: "🩺"
        }
    }
}

enum DocumentStatus: String, CaseIterable {
    case active = "Active"
    case expiring = "Expiring Soon"
    case expired = "Expired"
}

@Model
final class FarmDocument {
    var id: UUID
    var name: String
    var typeRaw: String
    var expirationDate: Date?
    var notes: String
    var imageFilename: String?
    var createdAt: Date

    init(
        name: String,
        type: FarmDocumentType,
        expirationDate: Date?,
        notes: String,
        imageFilename: String?
    ) {
        id = UUID()
        self.name = name
        typeRaw = type.rawValue
        self.expirationDate = expirationDate
        self.notes = notes
        self.imageFilename = imageFilename
        createdAt = .now
    }

    var type: FarmDocumentType {
        FarmDocumentType(rawValue: typeRaw) ?? .contract
    }

    var status: DocumentStatus {
        guard let expirationDate else { return .active }
        let start = Calendar.current.startOfDay(for: .now)
        let expiration = Calendar.current.startOfDay(for: expirationDate)
        if expiration < start { return .expired }
        let days = Calendar.current.dateComponents([.day], from: start, to: expiration).day ?? 0
        return days <= 30 ? .expiring : .active
    }
}

@Model
final class FarmProfile {
    var farmName: String
    var yearEstablished: String
    var location: String
    var taxReservePercentage: Double

    init(
        farmName: String = "",
        yearEstablished: String = "",
        location: String = "",
        taxReservePercentage: Double = 20
    ) {
        self.farmName = farmName
        self.yearEstablished = yearEstablished
        self.location = location
        self.taxReservePercentage = taxReservePercentage
    }
}

@Model
final class SchoolProgress {
    var articleID: String
    var isFavorite: Bool
    var completedItems: [Int]

    init(articleID: String, isFavorite: Bool = false, completedItems: [Int] = []) {
        self.articleID = articleID
        self.isFavorite = isFavorite
        self.completedItems = completedItems
    }
}

struct SchoolArticle: Identifiable {
    let id: String
    let section: String
    let title: String
    let body: String
    let checklist: [String]
}

extension SchoolArticle {
    static let all: [SchoolArticle] = [
        .init(
            id: "farm-budget",
            section: "Finance & Planning",
            title: "How to Build Your Farm Budget from Scratch",
            body: "Create a simple annual budget, track every income stream, and compare actual results with your plan each month.",
            checklist: [
                "List all income sources (eggs, meat, vegetables)",
                "Categorize monthly expenses",
                "Set profit targets for each quarter",
                "Review and adjust budget monthly",
                "Compare actual vs projected figures"
            ]
        ),
        .init(
            id: "cash-flow",
            section: "Finance & Planning",
            title: "Understanding Your Farm's Cash Flow",
            body: "Farm income is seasonal. Keep a buffer for months when feed, seed, and maintenance bills arrive before sales.",
            checklist: ["Map seasonal income", "List fixed monthly costs", "Build a three-month cash buffer"]
        ),
        .init(
            id: "tax-reserve",
            section: "Finance & Planning",
            title: "Tax Reserve: Why 20% is the Magic Number",
            body: "Setting aside part of every payment makes quarterly or annual tax bills predictable. Adjust the percentage for your local obligations.",
            checklist: ["Choose a reserve percentage", "Confirm each transfer", "Review the reserve monthly"]
        ),
        .init(
            id: "licenses",
            section: "Taxes & Law",
            title: "Essential Licenses for Poultry Farmers",
            body: "Requirements vary by location and sales channel. Keep licenses, veterinary certificates, and renewal dates together.",
            checklist: ["Check local zoning", "Confirm food-sale permits", "Record renewal dates"]
        ),
        .init(
            id: "deductions",
            section: "Taxes & Law",
            title: "Deductible Farm Expenses You Might Be Missing",
            body: "Keep receipts for feed, veterinary care, equipment, transport, and professional services. Ask a qualified tax adviser what applies locally.",
            checklist: ["Store every receipt", "Separate personal and farm spending", "Review categories before filing"]
        )
    ]
}

extension Double {
    var usd: String {
        formatted(.currency(code: "USD").precision(.fractionLength(0...2)))
    }
}
