import SwiftUI
import SwiftData

/// GridView — the full month-calendar view showing all daily ratings for a given month.
struct GridView: View {
    @EnvironmentObject var appModel: AppModel

    let year: Int
    let month: Int

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)
    private let dayLabels = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    var body: some View {
        ZStack {
            QMBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Summary metrics
                    metricsRow

                    // Day-of-week header
                    HStack(spacing: 0) {
                        ForEach(dayLabels, id: \.self) { d in
                            Text(d)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }

                    // Grid
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(gridCells, id: \.offset) { cell in
                            if let day = cell.day {
                                LargeDayCell(day: day, rating: cell.rating, isToday: cell.isToday)
                            } else {
                                Color.clear.frame(height: 52)
                            }
                        }
                    }

                    // Legend
                    legend
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle(monthTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Metrics row

    private var metricsRow: some View {
        let monthRatings = appModel.ratingsForMonth(year: year, month: month)
        let avg: String = {
            guard !monthRatings.isEmpty else { return "—" }
            let s = Double(monthRatings.reduce(0) { $0 + $1.stars }) / Double(monthRatings.count)
            return String(format: "%.1f", s)
        }()
        let filled = "\(monthRatings.count)/\(daysInMonth)"
        let best: String = {
            guard let b = monthRatings.max(by: { $0.stars < $1.stars }) else { return "—" }
            return "\(b.stars)★"
        }()
        return HStack(spacing: 12) {
            MetricTile(value: avg, label: "Avg stars")
            MetricTile(value: filled, label: "Days rated")
            MetricTile(value: best, label: "Best day")
        }
    }

    // MARK: - Legend

    private var legend: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Stars")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { s in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(starColor(s))
                            .frame(width: 10, height: 10)
                        Text("\(s)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .qmCard()
    }

    // MARK: - Grid data

    private struct CellData {
        let offset: Int
        let day: Int?
        let rating: DayRating?
        let isToday: Bool
    }

    private var gridCells: [CellData] {
        let cal = Calendar.current
        var comps = DateComponents()
        comps.year = year; comps.month = month; comps.day = 1
        guard let firstDay = cal.date(from: comps) else { return [] }
        let weekday = cal.component(.weekday, from: firstDay)
        let todayComps = cal.dateComponents([.year, .month, .day], from: Date())
        let isCurrentMonth = todayComps.year == year && todayComps.month == month
        let todayDay = todayComps.day ?? -1

        let ratingMap: [Int: DayRating] = {
            var m: [Int: DayRating] = [:]
            for r in appModel.ratings {
                let c = cal.dateComponents([.year, .month, .day], from: r.date)
                if c.year == year, c.month == month, let d = c.day { m[d] = r }
            }
            return m
        }()

        var cells: [CellData] = []
        let offset = weekday - 1
        for i in 0..<offset { cells.append(CellData(offset: i, day: nil, rating: nil, isToday: false)) }
        for d in 1...daysInMonth {
            cells.append(CellData(
                offset: offset + d - 1,
                day: d,
                rating: ratingMap[d],
                isToday: isCurrentMonth && d == todayDay
            ))
        }
        return cells
    }

    private var daysInMonth: Int {
        var comps = DateComponents(); comps.year = year; comps.month = month; comps.day = 1
        guard let first = Calendar.current.date(from: comps) else { return 30 }
        return Calendar.current.range(of: .day, in: .month, for: first)?.count ?? 30
    }

    private var monthTitle: String {
        var comps = DateComponents(); comps.year = year; comps.month = month; comps.day = 1
        guard let d = Calendar.current.date(from: comps) else { return "" }
        let df = DateFormatter(); df.dateFormat = "MMMM yyyy"
        return df.string(from: d)
    }

    private func starColor(_ stars: Int) -> Color {
        switch stars {
        case 1: return Color(hex: "#FF3B30").opacity(0.7)
        case 2: return Color(hex: "#FF9500").opacity(0.7)
        case 3: return Color(hex: "#FFCC00").opacity(0.8)
        case 4: return Color(hex: "#34C759").opacity(0.7)
        case 5: return Color.qmAccent
        default: return .secondary
        }
    }
}

// MARK: - Large day cell (for GridView)

struct LargeDayCell: View {
    let day: Int
    let rating: DayRating?
    let isToday: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(cellBackground)
                .frame(height: 52)
            VStack(spacing: 3) {
                Text("\(day)")
                    .font(.caption.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isToday ? Color.qmAccent : .primary)
                if let r = rating {
                    Text("\(r.stars)★")
                        .font(.caption2)
                        .foregroundStyle(Color.qmAccent)
                } else {
                    Circle()
                        .fill(Color.secondary.opacity(0.15))
                        .frame(width: 6, height: 6)
                }
            }
        }
    }

    private var cellBackground: Color {
        guard let r = rating else {
            return isToday ? Color.qmAccent.opacity(0.08) : Color.qmCard2
        }
        switch r.stars {
        case 1: return Color(hex: "#FF3B30").opacity(0.12)
        case 2: return Color(hex: "#FF9500").opacity(0.12)
        case 3: return Color(hex: "#FFCC00").opacity(0.15)
        case 4: return Color(hex: "#34C759").opacity(0.12)
        case 5: return Color.qmAccent.opacity(0.15)
        default: return Color.qmCard2
        }
    }
}

