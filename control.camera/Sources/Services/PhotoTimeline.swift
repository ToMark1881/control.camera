//
//  PhotoTimeline.swift
//  control.camera
//

import Foundation

struct PhotoDay: Equatable {
    /// The start of the day, nil for the photos without a date
    let date: Date?
    var count: Int
}

/// Counts over photos sorted by date, the oldest first. The ones without a date go before all
enum PhotoTimeline {

    static func days(of dates: [Date?], calendar: Calendar = .current) -> [PhotoDay] {
        var days: [PhotoDay] = []
        var currentDay: DateInterval?

        for date in dates {
            // Asking the calendar for every photo is slow on a big library
            let isSameDay = date.map({ currentDay?.contains($0) == true && $0 != currentDay?.end }) ?? (currentDay == nil)

            if isSameDay, !days.isEmpty {
                days[days.count - 1].count += 1
            } else {
                currentDay = date.flatMap({ calendar.dateInterval(of: .day, for: $0) })
                days.append(PhotoDay(date: currentDay?.start, count: 1))
            }
        }

        return days
    }

    /// - Returns: 0 when there are no photos
    static func closestIndex(to date: Date, count: Int, dateAt: (Int) -> Date?) -> Int {
        func distance(_ index: Int) -> TimeInterval {
            return abs((dateAt(index) ?? .distantPast).timeIntervalSince(date))
        }

        var lowerBound = 0
        var upperBound = count

        while lowerBound < upperBound {
            let middle = (lowerBound + upperBound) / 2

            if (dateAt(middle) ?? .distantPast) < date {
                lowerBound = middle + 1
            } else {
                upperBound = middle
            }
        }

        guard lowerBound > 0 else { return 0 }
        guard lowerBound < count else { return count - 1 }

        return distance(lowerBound - 1) < distance(lowerBound) ? lowerBound - 1 : lowerBound
    }

}
