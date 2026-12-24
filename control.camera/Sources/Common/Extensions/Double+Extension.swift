//
//  Double+Extension.swift
//  control.camera
//
//  Created by Vladyslav Vdovychenko on 28.02.2024.
//

import Foundation

extension Double {
    /// Rounds the double to decimal places value
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }

    /// A fractional value of a control: 0.5, 0.25. In German 0,5 and 0,25
    var controlDescription: String {
        return rounded(toPlaces: 2).formatted(.number.precision(.fractionLength(1...2)).grouping(.never))
    }
}
