import XCTest
import PanchapakshiCore

final class AppSmokeTests: XCTestCase {
    func testTodayScheduleHasTenYamams() {
        let s = PanchapakshiEngine.schedule(containing: .now, place: .chennai)
        XCTAssertEqual(s.yamams.count, 10)
        XCTAssertTrue(s.contains(.now))
    }

    func testEveryBirdHasWindows() {
        let s = PanchapakshiEngine.schedule(containing: .now, place: .chennai)
        for bird in Bird.allCases { XCTAssertEqual(s.windows(for: bird).count, 50) }
    }
}
