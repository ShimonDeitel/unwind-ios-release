import SwiftUI
import SwiftData

struct HomeView: View {
    var forceScreen: String? = nil

    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store

    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showInsights = false
    @State private var showRating = false

    private var todayRating: DayRating? { appModel.todayRating() }

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 24) {
                        // Tonight's rating card
                        tonightCard

                        // Month grid preview
                        monthGridCard

                        // Pro tile
                        proTile
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Unwind")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(Color.qmAccent)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(store)
                    .environmentObject(appModel)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showInsights) {
                InsightsView()
                    .environmentObject(appModel)
                    .environmentObject(store)
            }
            .sheet(isPresented: $showRating) {
                RatingEntryView()
                    .environmentObject(appModel)
            }
            .onAppear {
                if let s = forceScreen {
                    switch s {
                    case "insights": showInsights = true
                    case "paywall": showPaywall = true
                    case "settings": showSettings = true
                    default: break
                    }
                }
            }
        }
    }

    // MARK: - Tonight card

    private var tonightCard: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Tonight")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Text(Date(), style: .date)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let r = todayRating {
                // Already rated today
                VStack(spacing: 6) {
                    starRow(stars: r.stars)
                    if let line = r.line, !line.isEmpty {
                        Text(line)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                Button("Edit tonight's rating") {
                    Haptics.tap()
                    showRating = true
                }
                .softButton()
            } else {
                // Not yet rated
                VStack(spacing: 4) {
                    Image(systemName: "moon.stars")
                        .font(.system(size: 36))
                        .foregroundStyle(Color.qmAccent)
                    Text("Rate today before you sleep")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)

                Button("Rate today") {
                    Haptics.tap()
                    showRating = true
                }
                .prominentButton()
            }
        }
        .qmCard()
    }

    // MARK: - Month grid card

    private var monthGridCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(monthTitle)
                .font(.headline)
            MiniMonthGrid(year: currentYear, month: currentMonth, ratings: appModel.ratings)
        }
        .qmCard()
    }

    // MARK: - Pro tile

    private var proTile: some View {
        Button {
            Haptics.tap()
            if store.isPro { showInsights = true } else { showPaywall = true }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.title2)
                    .foregroundStyle(Color.qmAccent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.isPro ? "Unwind Pro" : "Unlock Unwind Pro")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(store.isPro ? "View your full history and insights" : "Year history, tags, recaps — \(store.displayPrice)/mo")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .qmCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func starRow(stars: Int) -> some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= stars ? "star.fill" : "star")
                    .foregroundStyle(i <= stars ? Color.qmAccent : Color.secondary.opacity(0.4))
                    .font(.title2)
            }
        }
    }

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }
    private var currentMonth: Int { Calendar.current.component(.month, from: Date()) }

    private var monthTitle: String {
        let df = DateFormatter()
        df.dateFormat = "MMMM yyyy"
        return df.string(from: Date())
    }
}

// MARK: - Mini month grid (inline)

struct MiniMonthGrid: View {
    let year: Int
    let month: Int
    let ratings: [DayRating]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
    private let dayLabels = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        VStack(spacing: 6) {
            // Day-of-week header
            HStack(spacing: 0) {
                ForEach(dayLabels.indices, id: \.self) { i in
                    Text(dayLabels[i])
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(gridCells, id: \.offset) { cell in
                    if let day = cell.day {
                        DayCell(day: day, rating: cell.rating, isToday: cell.isToday)
                    } else {
                        Color.clear.frame(height: 34)
                    }
                }
            }
        }
    }

    private struct CellData {
        let offset: Int
        let day: Int?
        let rating: DayRating?
        let isToday: Bool
    }

    private var gridCells: [CellData] {
        let cal = Calendar.current
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = 1
        guard let firstDay = cal.date(from: comps) else { return [] }
        let weekday = cal.component(.weekday, from: firstDay) // 1=Sun
        let daysInMonth = cal.range(of: .day, in: .month, for: firstDay)?.count ?? 30
        let today = cal.component(.day, from: Date())
        let isCurrentMonth = cal.component(.year, from: Date()) == year && cal.component(.month, from: Date()) == month

        let ratingMap: [Int: DayRating] = {
            var m: [Int: DayRating] = [:]
            for r in ratings {
                let c = cal.dateComponents([.year, .month, .day], from: r.date)
                if c.year == year, c.month == month, let d = c.day { m[d] = r }
            }
            return m
        }()

        var cells: [CellData] = []
        let offset = weekday - 1
        for i in 0..<offset {
            cells.append(CellData(offset: i, day: nil, rating: nil, isToday: false))
        }
        for d in 1...daysInMonth {
            cells.append(CellData(
                offset: offset + d - 1,
                day: d,
                rating: ratingMap[d],
                isToday: isCurrentMonth && d == today
            ))
        }
        return cells
    }
}

struct DayCell: View {
    let day: Int
    let rating: DayRating?
    let isToday: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(cellBackground)
                .frame(height: 34)
            VStack(spacing: 1) {
                Text("\(day)")
                    .font(.caption2.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isToday ? Color.qmAccent : .primary)
                if let r = rating {
                    starsIndicator(stars: r.stars)
                }
            }
        }
    }

    private var cellBackground: Color {
        if isToday { return Color.qmAccent.opacity(0.1) }
        return Color.qmCard2
    }

    private func starsIndicator(stars: Int) -> some View {
        HStack(spacing: 1) {
            ForEach(1...5, id: \.self) { i in
                Circle()
                    .fill(i <= stars ? Color.qmAccent : Color.secondary.opacity(0.2))
                    .frame(width: 3, height: 3)
            }
        }
    }
}

// MARK: - Rating Entry Sheet

struct RatingEntryView: View {
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var stars: Int = 3
    @State private var line: String = ""
    @State private var tagInput: String = ""
    @State private var saved = false

    private let suggestedTags = ["work", "family", "health", "fun", "rest", "social", "creative", "outdoor"]

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 28) {
                        // Stars selector
                        VStack(spacing: 10) {
                            Text("How was today?")
                                .font(.title3.weight(.semibold))
                            starPicker
                            Text(starLabel)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .qmCard()

                        // One-line reflection
                        VStack(alignment: .leading, spacing: 8) {
                            Text("One line (optional)")
                                .font(.subheadline.weight(.medium))
                            TextField("What made today what it was?", text: $line, axis: .vertical)
                                .lineLimit(2...4)
                                .padding(12)
                                .background(Color.qmField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .qmCard()

                        // Tag
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Tag (optional)")
                                .font(.subheadline.weight(.medium))
                            TextField("e.g. work, rest, family", text: $tagInput)
                                .padding(12)
                                .background(Color.qmField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            // Suggested tags
                            FlowLayout(spacing: 8) {
                                ForEach(suggestedTags, id: \.self) { tag in
                                    Button(tag) {
                                        Haptics.tap()
                                        tagInput = tag
                                    }
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(tagInput == tag ? Color.qmAccent.opacity(0.15) : Color.qmCard2, in: Capsule())
                                    .foregroundStyle(tagInput == tag ? Color.qmAccent : .secondary)
                                }
                            }
                        }
                        .qmCard()

                        Button("Save tonight's rating") {
                            Haptics.success()
                            appModel.saveRating(
                                stars: stars,
                                line: line.isEmpty ? nil : line,
                                tagName: tagInput.isEmpty ? nil : tagInput.lowercased()
                            )
                            dismiss()
                        }
                        .prominentButton()
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Rate Your Day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var starPicker: some View {
        HStack(spacing: 12) {
            ForEach(1...5, id: \.self) { i in
                Button {
                    Haptics.tap()
                    stars = i
                } label: {
                    Image(systemName: i <= stars ? "star.fill" : "star")
                        .font(.system(size: 36))
                        .foregroundStyle(i <= stars ? Color.qmAccent : Color.secondary.opacity(0.3))
                        .scaleEffect(i == stars ? 1.15 : 1.0)
                        .animation(.spring(response: 0.25), value: stars)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var starLabel: String {
        switch stars {
        case 1: return "Rough"
        case 2: return "Below average"
        case 3: return "Okay"
        case 4: return "Good"
        case 5: return "Great"
        default: return ""
        }
    }
}

// MARK: - Simple flow layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowH: CGFloat = 0
        for sv in subviews {
            let s = sv.sizeThatFits(.unspecified)
            if x + s.width > width, x > 0 {
                y += rowH + spacing
                x = 0; rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
        y += rowH
        return CGSize(width: width, height: y)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowH: CGFloat = 0
        for sv in subviews {
            let s = sv.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX {
                y += rowH + spacing
                x = bounds.minX; rowH = 0
            }
            sv.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}
