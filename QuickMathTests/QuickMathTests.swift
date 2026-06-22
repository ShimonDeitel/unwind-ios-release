import XCTest
@testable import QuickMath

final class QuickMathTests: XCTestCase {

    @MainActor
    func testStoreStartsLocked() async {
        let store = Store()
        XCTAssertFalse(store.isPro, "Pro must start locked")
        XCTAssertEqual(Store.productID, "unwind_pro_monthly")
    }

    @MainActor
    func testAppModelMakeContainer() {
        let container = AppModel.makeContainer()
        let model = AppModel(container: container)
        XCTAssertTrue(model.ratings.isEmpty, "Fresh model should have no ratings")
        XCTAssertTrue(model.tags.isEmpty, "Fresh model should have no tags")
    }

    @MainActor
    func testSaveAndRetrieveRating() {
        let container = AppModel.makeContainer()
        let model = AppModel(container: container)
        model.saveRating(stars: 4, line: "Good day", tagName: "work")
        XCTAssertEqual(model.ratings.count, 1)
        XCTAssertEqual(model.ratings[0].stars, 4)
        XCTAssertEqual(model.ratings[0].line, "Good day")
        XCTAssertEqual(model.ratings[0].topTag, "work")
        XCTAssertEqual(model.tags.count, 1)
        XCTAssertEqual(model.tags[0].name, "work")
    }

    @MainActor
    func testCurrentStreak() {
        let container = AppModel.makeContainer()
        let model = AppModel(container: container)
        model.saveRating(stars: 3, line: nil, tagName: nil)
        XCTAssertEqual(model.currentStreak(), 1)
    }

    @MainActor
    func testDeleteAllData() {
        let container = AppModel.makeContainer()
        let model = AppModel(container: container)
        model.saveRating(stars: 5, line: "Great", tagName: "fun")
        XCTAssertFalse(model.ratings.isEmpty)
        model.deleteAllData()
        XCTAssertTrue(model.ratings.isEmpty)
        XCTAssertTrue(model.tags.isEmpty)
    }
}
