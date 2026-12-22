//
//  PhotoTimelineTests.swift
//  control.cameraTests
//

import XCTest
@testable import control_camera

final class PhotoTimelineTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        return calendar
    }()

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func testPhotosAreGroupedByDays() {
        let dates = [nil, nil, date(18, 0), date(18, 23, 59), date(19, 0), date(21, 12)]

        XCTAssertEqual(PhotoTimeline.days(of: dates, calendar: calendar),
                       [PhotoDay(date: nil, count: 2),
                        PhotoDay(date: date(18, 0), count: 2),
                        PhotoDay(date: date(19, 0), count: 1),
                        PhotoDay(date: date(21, 0), count: 1)])
        XCTAssertTrue(PhotoTimeline.days(of: [], calendar: calendar).isEmpty)
    }

    func testClosestPhotoIsFound() {
        let dates = [nil, date(18, 10), date(18, 12), date(20, 10)]
        let closest = { PhotoTimeline.closestIndex(to: $0, count: dates.count, dateAt: { dates[$0] }) }

        XCTAssertEqual(closest(self.date(1, 0)), 1)
        XCTAssertEqual(closest(self.date(18, 12)), 2)
        XCTAssertEqual(closest(self.date(18, 13)), 2)
        XCTAssertEqual(closest(self.date(20, 9)), 3)
        XCTAssertEqual(closest(self.date(22, 0)), 3)
        XCTAssertEqual(PhotoTimeline.closestIndex(to: date(1, 0), count: 0, dateAt: { _ in nil }), 0)
    }

}
