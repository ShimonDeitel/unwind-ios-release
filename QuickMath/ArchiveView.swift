import SwiftUI
import SwiftData

/// InsightsView — Pro feature: full history, tags, streaks, best/worst recaps.
struct InsightsView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())

    private var availableYears: [Int] {
        let cal = Calendar.current
        let years = Set(appModel.ratings.map { cal.component(.year, from: $0.date) })
        return years.sorted(by: >)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                if appModel.ratings.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Year selector
                            if availableYears.count > 1 { yearPicker }

                            // Overall stats
                            overallStats

                            // Year grid of months
                            yearMonthsSection

                            // Tag breakdown
                            if !appModel.tags.isEmpty { tagSection }

                            // Best / Worst
                            highlightsSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "moon.zzz")
                .font(.system(size: 48))
                .foregroundStyle(Color.qmAccent)
            Text("No ratings yet")
                .font(.title3.weight(.semibold))
            Text("Rate tonight and come back tomorrow.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }

    // MARK: - Year picker

    private var yearPicker: some View {
        Picker("Year", selection: $selectedYear) {
            ForEach(availableYears, id: \.self) { y in
                Text(String(y)).tag(y)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Overall stats

    private var overallStats: some View {
        let totalRatings = appModel.ratings.count
        let streak = appModel.currentStreak()
        let avg: String = {
            guard let a = appModel.averageStars() else { return "—" }
            return String(format: "%.1f", a)
        }()

        return HStack(spacing: 12) {
            MetricTile(value: "\(totalRatings)", label: "Days rated")
            MetricTile(value: avg, label: "All-time avg")
            MetricTile(value: "\(streak)", label: "Day streak")
        }
    }

    // MARK: - Year months grid

    private var yearMonthsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(String(selectedYear)) at a glance")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(1...12, id: \.self) { month in
                    MonthSummaryTile(year: selectedYear, month: month, ratings: appModel.ratingsForMonth(year: selectedYear, month: month))
                }
            }
        }
        .qmCard()
    }

    // MARK: - Tag section

    private var tagSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What drives your days")
                .font(.headline)
            ForEach(appModel.tags.prefix(8)) { tag in
                HStack {
                    Text(tag.name)
                        .font(.subheadline)
                    Spacer()
                    Text("\(tag.count) days")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    // mini bar
                    let maxCount = appModel.tags.first?.count ?? 1
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.qmAccent)
                        .frame(width: CGFloat(tag.count) / CGFloat(maxCount) * 60, height: 8)
                }
            }
        }
        .qmCard()
    }

    // MARK: - Highlights

    private var highlightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Highlights")
                .font(.headline)
            if let best = appModel.bestDay() {
                HighlightRow(label: "Best day", rating: best, accent: Color.qmCorrect)
            }
            if let worst = appModel.worstDay() {
                HighlightRow(label: "Roughest day", rating: worst, accent: Color.qmWrong)
            }
        }
        .qmCard()
    }
}

// MARK: - Month summary tile

struct MonthSummaryTile: View {
    let year: Int
    let month: Int
    let ratings: [DayRating]

    private var monthAbbrev: String {
        let df = DateFormatter()
        df.dateFormat = "MMM"
        var c = DateComponents(); c.year = year; c.month = month; c.day = 1
        return df.string(from: Calendar.current.date(from: c) ?? Date())
    }

    private var avgStars: Double? {
        guard !ratings.isEmpty else { return nil }
        return Double(ratings.reduce(0) { $0 + $1.stars }) / Double(ratings.count)
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(monthAbbrev)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            if let avg = avgStars {
                Text(String(format: "%.1f", avg))
                    .font(.headline)
                    .foregroundStyle(Color.qmAccent)
                Text("\(ratings.count)d")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("—")
                    .font(.headline)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.qmCard2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Highlight row

struct HighlightRow: View {
    let label: String
    let rating: DayRating
    let accent: Color

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(accent.opacity(0.15))
                .frame(width: 36, height: 36)
                .overlay(
                    Text("\(rating.stars)★")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(accent)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline.weight(.medium))
                Text(rating.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let line = rating.line, !line.isEmpty {
                    Text(line)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
        }
    }
}
