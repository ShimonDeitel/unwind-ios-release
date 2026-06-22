import SwiftUI
import SwiftData

// MARK: - SwiftData models

@Model
final class DayRating {
    var id: UUID
    var date: Date
    var stars: Int
    var line: String?
    var topTag: String?

    init(id: UUID = UUID(), date: Date, stars: Int, line: String? = nil, topTag: String? = nil) {
        self.id = id
        self.date = date
        self.stars = stars
        self.line = line
        self.topTag = topTag
    }
}

@Model
final class DayTag {
    var id: UUID
    var name: String
    var count: Int

    init(id: UUID = UUID(), name: String, count: Int = 0) {
        self.id = id
        self.name = name
        self.count = count
    }
}

// MARK: - AppModel

@MainActor
final class AppModel: ObservableObject {
    let container: ModelContainer
    weak var store: Store?

    @Published private(set) var ratings: [DayRating] = []
    @Published private(set) var tags: [DayTag] = []

    init(container: ModelContainer) {
        self.container = container
        reload()
    }

    static func makeContainer() -> ModelContainer {
        let schema = Schema([DayRating.self, DayTag.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            if let c = try? ModelContainer(for: schema, configurations: [fallback]) {
                return c
            }
            fatalError("Cannot create ModelContainer: \(error)")
        }
    }

    func reload() {
        let ctx = container.mainContext
        ratings = (try? ctx.fetch(FetchDescriptor<DayRating>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []
        tags = (try? ctx.fetch(FetchDescriptor<DayTag>(sortBy: [SortDescriptor(\.count, order: .reverse)]))) ?? []
    }

    func refresh() { reload() }

    // MARK: - Day rating for a given calendar date

    func rating(for date: Date) -> DayRating? {
        let cal = Calendar.current
        return ratings.first { cal.isDate($0.date, inSameDayAs: date) }
    }

    func todayRating() -> DayRating? { rating(for: Date()) }

    func saveRating(date: Date = Date(), stars: Int, line: String?, tagName: String?) {
        let ctx = container.mainContext
        let cal = Calendar.current

        // upsert
        if let existing = ratings.first(where: { cal.isDate($0.date, inSameDayAs: date) }) {
            // remove old tag reference
            if let old = existing.topTag {
                upsertTag(name: old, delta: -1, in: ctx)
            }
            existing.stars = stars
            existing.line = line
            existing.topTag = tagName
        } else {
            let r = DayRating(date: date, stars: stars, line: line, topTag: tagName)
            ctx.insert(r)
        }

        if let t = tagName, !t.isEmpty {
            upsertTag(name: t, delta: 1, in: ctx)
        }

        try? ctx.save()
        reload()
    }

    private func upsertTag(name: String, delta: Int, in ctx: ModelContext) {
        if let existing = tags.first(where: { $0.name == name }) {
            existing.count = max(0, existing.count + delta)
        } else if delta > 0 {
            ctx.insert(DayTag(name: name, count: 1))
        }
    }

    // MARK: - Stats helpers

    func averageStars() -> Double? {
        guard !ratings.isEmpty else { return nil }
        let sum = ratings.reduce(0) { $0 + $1.stars }
        return Double(sum) / Double(ratings.count)
    }

    func bestDay() -> DayRating? { ratings.max(by: { $0.stars < $1.stars }) }
    func worstDay() -> DayRating? { ratings.min(by: { $0.stars < $1.stars }) }

    func ratingsForMonth(year: Int, month: Int) -> [DayRating] {
        let cal = Calendar.current
        return ratings.filter {
            let c = cal.dateComponents([.year, .month], from: $0.date)
            return c.year == year && c.month == month
        }
    }

    func currentStreak() -> Int {
        let cal = Calendar.current
        var streak = 0
        var day = cal.startOfDay(for: Date())
        let dateSet = Set(ratings.map { cal.startOfDay(for: $0.date) })
        while dateSet.contains(day) {
            streak += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return streak
    }

    // MARK: - Delete

    func deleteAllData() {
        let ctx = container.mainContext
        try? ctx.delete(model: DayRating.self)
        try? ctx.delete(model: DayTag.self)
        try? ctx.save()
        reload()
    }
}
