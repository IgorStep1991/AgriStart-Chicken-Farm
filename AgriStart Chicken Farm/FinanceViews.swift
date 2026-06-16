import SwiftUI
import SwiftData
import Charts

struct FinanceView: View {
    @Query(sort: \FinanceEntry.date, order: .reverse) private var entries: [FinanceEntry]
    @Environment(\.modelContext) private var modelContext
    @State private var selectedKind: FinanceKind = .expense
    @State private var showingAdd = false
    @State private var pendingDeletion: FinanceEntry?

    private var filteredEntries: [FinanceEntry] {
        entries.filter { $0.kind == selectedKind }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(
                    title: "Finance",
                    addAccessibilityLabel: "Add finance entry",
                    addAction: { showingAdd = true }
                )

                Picker("Finance type", selection: $selectedKind) {
                    Text("Expenses").tag(FinanceKind.expense)
                    Text("Income").tag(FinanceKind.income)
                }
                .pickerStyle(.segmented)

                if entries.isEmpty {
                    EmptyStateView(
                        emoji: "📈",
                        title: "Start tracking your farm",
                        message: "Add your first income or expense to see totals, trends, and tax reserve progress.",
                        actionTitle: "Add \(selectedKind == .expense ? "Expense" : "Income")",
                        action: { showingAdd = true }
                    )
                } else {
                    FinanceTrendCard(entries: entries)
                    TaxReserveChart(entries: entries)

                    HStack {
                        Text(selectedKind == .expense ? "Recent Expenses" : "Recent Income")
                            .font(.title3.bold())
                        Spacer()
                        Text("Total: \(filteredEntries.reduce(0) { $0 + $1.amount }.usd)")
                            .foregroundStyle(selectedKind == .expense ? AppTheme.pink : AppTheme.green)
                            .fontWeight(.semibold)
                    }

                    if filteredEntries.isEmpty {
                        EmptyStateView(
                            emoji: selectedKind == .expense ? "🧾" : "💵",
                            title: "No \(selectedKind.rawValue) yet",
                            message: "Your saved \(selectedKind.rawValue) entries will appear here.",
                            actionTitle: "Add \(selectedKind == .expense ? "Expense" : "Income")",
                            action: { showingAdd = true }
                        )
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredEntries) { entry in
                                FinanceEntryRow(entry: entry)
                                    .contextMenu {
                                        Button("Delete", role: .destructive) {
                                            pendingDeletion = entry
                                        }
                                    }
                            }
                        }
                    }
                }

                Button {
                    showingAdd = true
                } label: {
                    Label(
                        "Add \(selectedKind == .expense ? "Expense" : "Income")",
                        systemImage: "plus"
                    )
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding()
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAdd) {
            if selectedKind == .expense {
                AddExpenseView()
            } else {
                AddIncomeView()
            }
        }
        .confirmationDialog(
            "Delete this entry?",
            isPresented: Binding(
                get: { pendingDeletion != nil },
                set: { if !$0 { pendingDeletion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let pendingDeletion {
                    modelContext.delete(pendingDeletion)
                }
                pendingDeletion = nil
            }
            Button("Cancel", role: .cancel) { pendingDeletion = nil }
        } message: {
            Text("This action cannot be undone.")
        }
        .appScreen()
    }
}

struct FinanceTrendCard: View {
    let entries: [FinanceEntry]

    private var chartData: [(day: Date, income: Double, expense: Double)] {
        let calendar = Calendar.current
        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: .now) else { return nil }
            let matching = entries.filter { calendar.isDate($0.date, inSameDayAs: day) }
            return (
                day,
                matching.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount },
                matching.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
            )
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel(text: "Weekly Income vs Expenses")
            Chart {
                ForEach(chartData, id: \.day) { item in
                    LineMark(x: .value("Day", item.day), y: .value("Income", item.income))
                        .foregroundStyle(by: .value("Type", "Income"))
                        .interpolationMethod(.catmullRom)
                    LineMark(x: .value("Day", item.day), y: .value("Expenses", item.expense))
                        .foregroundStyle(by: .value("Type", "Expenses"))
                        .interpolationMethod(.catmullRom)
                }
            }
            .chartForegroundStyleScale(["Income": AppTheme.green, "Expenses": AppTheme.pink])
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) {
                    AxisValueLabel(format: .dateTime.weekday(.narrow))
                }
            }
            .frame(height: 180)
        }
        .appCard()
    }
}

struct TaxReserveChart: View {
    let entries: [FinanceEntry]

    private var monthly: [(month: Date, amount: Double)] {
        let calendar = Calendar.current
        return (0..<6).reversed().compactMap { offset in
            guard let month = calendar.date(byAdding: .month, value: -offset, to: .now) else { return nil }
            let amount = entries.filter {
                $0.kind == .income && calendar.isDate($0.date, equalTo: month, toGranularity: .month)
            }.reduce(0) { $0 + $1.taxReserveAmount }
            return (month, amount)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel(text: "Tax Reserve Growth")
            Chart(monthly, id: \.month) { item in
                BarMark(
                    x: .value("Month", item.month, unit: .month),
                    y: .value("Reserve", item.amount)
                )
                .foregroundStyle(AppTheme.gold)
                .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks {
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                }
            }
            .frame(height: 150)
        }
        .appCard()
    }
}

struct FinanceEntryRow: View {
    let entry: FinanceEntry

    var body: some View {
        HStack(spacing: 12) {
            Text(emoji)
                .font(.title3)
                .frame(width: 42, height: 42)
                .background(Color.white.opacity(0.07))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name).fontWeight(.semibold)
                HStack {
                    Text(entry.category)
                    Text(entry.date, format: .dateTime.month(.abbreviated).day())
                }
                .font(.caption)
                .foregroundStyle(AppTheme.muted)
            }
            Spacer()
            Text("\(entry.kind == .expense ? "-" : "+")\(entry.amount.usd)")
                .font(.headline)
                .foregroundStyle(entry.kind == .expense ? AppTheme.pink : AppTheme.green)
        }
        .appCard(padding: 14)
    }

    private var emoji: String {
        if entry.kind == .expense {
            return ExpenseCategory(rawValue: entry.category)?.emoji ?? "🧾"
        }
        return IncomeCategory(rawValue: entry.category)?.emoji ?? "💵"
    }
}

struct AddExpenseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var name = ""
    @State private var quantity = ""
    @State private var amountText = ""
    @State private var category: ExpenseCategory = .feed
    @State private var errorMessage: String?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    AmountEditor(title: "Expense Amount", text: $amountText, color: AppTheme.pink)
                        .focused($focused)
                    SectionLabel(text: "Expense Name")
                    FormField(icon: "tag", placeholder: "e.g. Layer mash feed", text: $name)
                    SectionLabel(text: "Quantity")
                    FormField(icon: "number", placeholder: "e.g. 50 kg", text: $quantity)
                    SectionLabel(text: "Category")
                    LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                        ForEach(ExpenseCategory.allCases) { item in
                            EmojiChoice(value: item, selection: $category, emoji: item.emoji, title: item.rawValue)
                        }
                    }
                    if let errorMessage { ErrorBanner(message: errorMessage) }
                    Button("Save Expense", action: save)
                        .buttonStyle(PrimaryButtonStyle())
                }
                .padding()
            }
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focused = false
                        dismissKeyboard()
                    }
                }
            }
            .appScreen()
        }
    }

    private func save() {
        guard let amount = parsedAmount, amount > 0 else {
            errorMessage = "Enter an expense amount greater than zero."
            return
        }
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Enter a clear name for this expense."
            return
        }
        modelContext.insert(FinanceEntry(
            kind: .expense,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            amount: amount,
            quantity: quantity.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category.rawValue
        ))
        dismiss()
    }

    private var parsedAmount: Double? {
        Double(amountText.replacingOccurrences(of: ",", with: "."))
    }
}

struct AddIncomeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [FarmProfile]
    @State private var amountText = ""
    @State private var category: IncomeCategory = .eggs
    @State private var buyer = ""
    @State private var notes = ""
    @State private var errorMessage: String?
    @State private var pendingEntry: FinanceEntry?
    @FocusState private var focused: Bool

    private var reservePercentage: Double { profiles.first?.taxReservePercentage ?? 20 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    AmountEditor(title: "Income Amount", text: $amountText, color: AppTheme.green)
                        .focused($focused)
                    SectionLabel(text: "Income Category")
                    LazyVGrid(columns: [.init(.flexible()), .init(.flexible()), .init(.flexible())], spacing: 10) {
                        ForEach(IncomeCategory.allCases) { item in
                            EmojiChoice(value: item, selection: $category, emoji: item.emoji, title: item.rawValue)
                        }
                    }
                    SectionLabel(text: "Buyer")
                    FormField(icon: "person", placeholder: "e.g. Rivera Market", text: $buyer)
                    SectionLabel(text: "Notes (Optional)")
                    FormField(icon: "doc.text", placeholder: "e.g. Weekly contract delivery", text: $notes)
                    if let errorMessage { ErrorBanner(message: errorMessage) }
                    Button("Save Income", action: save)
                        .buttonStyle(PrimaryButtonStyle())
                }
                .padding()
            }
            .navigationTitle("Add Income")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focused = false
                        dismissKeyboard()
                    }
                }
            }
            .sheet(item: $pendingEntry) { entry in
                TaxReservePrompt(
                    amount: entry.amount * reservePercentage / 100,
                    percentage: reservePercentage,
                    onSave: {
                        entry.taxReserveAmount = entry.amount * reservePercentage / 100
                        dismiss()
                    },
                    onSkip: { dismiss() }
                )
                .presentationDetents([.medium])
                .interactiveDismissDisabled()
            }
            .appScreen()
        }
    }

    private func save() {
        guard let amount = Double(amountText.replacingOccurrences(of: ",", with: ".")), amount > 0 else {
            errorMessage = "Enter an income amount greater than zero."
            return
        }
        let entry = FinanceEntry(
            kind: .income,
            name: category.rawValue,
            amount: amount,
            category: category.rawValue,
            counterparty: buyer.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(entry)
        pendingEntry = entry
    }
}

struct AmountEditor: View {
    let title: String
    @Binding var text: String
    let color: Color

    var body: some View {
        VStack(spacing: 12) {
            SectionLabel(text: title)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, alignment: .center)
            HStack(spacing: 8) {
                Text("$").font(.largeTitle.bold()).foregroundStyle(color)
                TextField("0.00", text: $text)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 190)
            }
        }
        .padding(22)
        .background(color.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18).stroke(color.opacity(0.35))
        }
    }
}

struct TaxReservePrompt: View {
    let amount: Double
    let percentage: Double
    let onSave: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Text("🐷")
                .font(.system(size: 42))
                .frame(width: 68, height: 68)
                .background(AppTheme.gold)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            Text("We recommend setting aside \(percentage.formatted(.number.precision(.fractionLength(0))))% for your Tax Reserve.")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text("That's \(amount.usd) from this income.")
                .foregroundStyle(AppTheme.muted)
            Button("Save to Tax Reserve", action: onSave)
                .buttonStyle(PrimaryButtonStyle())
            Button("Skip", action: onSkip)
                .foregroundStyle(AppTheme.muted)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(AppTheme.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(24)
        .appScreen()
    }
}
