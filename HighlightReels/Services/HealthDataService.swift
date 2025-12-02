//
//  HealthDataService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import HealthKit

/// Service for fetching health data (steps, workouts) from HealthKit
class HealthDataService {
    private let healthStore = HKHealthStore()
    
    /// Fetches average daily steps over the specified date range
    func fetchAverageSteps(in dateRange: DateInterval) async throws -> Double? {
        guard HKHealthStore.isHealthDataAvailable() else {
            return nil
        }
        
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        
        // Check authorization status - handle missing entitlement gracefully
        let status: HKAuthorizationStatus
        do {
            status = healthStore.authorizationStatus(for: stepType)
        } catch {
            // HealthKit entitlement not configured
            return nil
        }
        
        guard status == .sharingAuthorized else {
            return nil // Permission not granted, return nil gracefully
        }
        
        let calendar = Calendar.current
        var totalSteps: Double = 0
        var dayCount = 0
        
        var currentDate = dateRange.start
        while currentDate <= dateRange.end {
            let startOfDay = calendar.startOfDay(for: currentDate)
            let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? currentDate
            
            let predicate = HKQuery.predicateForSamples(
                withStart: startOfDay,
                end: endOfDay,
                options: .strictStartDate
            )
            
            let steps = try await queryStepCount(predicate: predicate)
            totalSteps += steps
            dayCount += 1
            
            guard let nextDate = calendar.date(byAdding: .day, value: 1, to: currentDate) else {
                break
            }
            currentDate = nextDate
        }
        
        return dayCount > 0 ? totalSteps / Double(dayCount) : nil
    }
    
    private func queryStepCount(predicate: NSPredicate) async throws -> Double {
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                let steps = result?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                continuation.resume(returning: steps)
            }
            
            healthStore.execute(query)
        }
    }
    
    /// Fetches workout count and types from the specified date range
    func fetchWorkouts(in dateRange: DateInterval) async throws -> (count: Int, types: [String]) {
        guard HKHealthStore.isHealthDataAvailable() else {
            return (0, [])
        }
        
        let workoutType = HKObjectType.workoutType()
        
        // Check authorization status - handle missing entitlement gracefully
        let status: HKAuthorizationStatus
        do {
            status = healthStore.authorizationStatus(for: workoutType)
        } catch {
            // HealthKit entitlement not configured
            return (0, [])
        }
        
        guard status == .sharingAuthorized else {
            return (0, []) // Permission not granted, return empty gracefully
        }
        
        let predicate = HKQuery.predicateForSamples(
            withStart: dateRange.start,
            end: dateRange.end,
            options: .strictStartDate
        )
        
        return try await queryWorkouts(predicate: predicate)
    }
    
    private func queryWorkouts(predicate: NSPredicate) async throws -> (count: Int, types: [String]) {
        let workoutType = HKObjectType.workoutType()
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: workoutType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                let workouts = samples as? [HKWorkout] ?? []
                let types = Array(Set(workouts.compactMap { $0.workoutActivityType.name }))
                
                continuation.resume(returning: (workouts.count, types))
            }
            
            healthStore.execute(query)
        }
    }
}

// Extension to get readable workout type names
extension HKWorkoutActivityType {
    var name: String {
        switch self {
        case .running: return "Running"
        case .cycling: return "Cycling"
        case .walking: return "Walking"
        case .yoga: return "Yoga"
        case .functionalStrengthTraining: return "Strength Training"
        case .traditionalStrengthTraining: return "Strength Training"
        case .swimming: return "Swimming"
        case .hiking: return "Hiking"
        case .tennis: return "Tennis"
        case .basketball: return "Basketball"
        case .soccer: return "Soccer"
        default: return "Workout"
        }
    }
}

