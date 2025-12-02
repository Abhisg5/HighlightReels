//
//  DateRangeUtils.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

extension Date {
    /// Returns true if the date falls on a weekend
    var isWeekend: Bool {
        let weekday = Calendar.current.component(.weekday, from: self)
        return weekday == 1 || weekday == 7 // Sunday or Saturday
    }
    
    /// Returns a string representation of the day and rough time of day
    var dayAndTimeOfDay: String {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: self)
        let hour = calendar.component(.hour, from: self)
        
        let dayName: String
        switch weekday {
        case 1: dayName = "Sunday"
        case 2: dayName = "Monday"
        case 3: dayName = "Tuesday"
        case 4: dayName = "Wednesday"
        case 5: dayName = "Thursday"
        case 6: dayName = "Friday"
        case 7: dayName = "Saturday"
        default: dayName = "Day"
        }
        
        let timeOfDay: String
        switch hour {
        case 0..<6: timeOfDay = "night"
        case 6..<12: timeOfDay = "morning"
        case 12..<17: timeOfDay = "afternoon"
        case 17..<21: timeOfDay = "evening"
        default: timeOfDay = "night"
        }
        
        return "\(dayName) \(timeOfDay)"
    }
}

