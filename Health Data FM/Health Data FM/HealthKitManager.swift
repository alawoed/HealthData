//
//  HealthKitManager.swift
//  Health Data FM
//
//  Created by GRIPHCON on 10/23/25.
//


import Foundation
#if !targetEnvironment(simulator)
import HealthKit
#endif

class HealthKitManager {
    static let shared = HealthKitManager()
#if !targetEnvironment(simulator)
    private let healthStore = HKHealthStore()
#endif
    private init() {}

    func requestAuthorization(completion: @escaping (Bool, Error?) -> Void) {
#if targetEnvironment(simulator)
        print("Health data not available on simulator.")
        completion(false, nil)
        return
#else
        guard HKHealthStore.isHealthDataAvailable() else {
            print("Health data not available on this device.")
            completion(false, nil)
            return
        }
        let readTypes: Set<HKObjectType> = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        ]
        healthStore.requestAuthorization(toShare: [], read: readTypes) { success, error in
            if success {
                print("✅ HealthKit authorization granted.")
            } else {
                print("❌ HealthKit authorization failed:", error?.localizedDescription ?? "Unknown error")
            }
            completion(success, error)
        }
#endif
    }

    func fetchTodayData(completion: @escaping ([String: Double]) -> Void) {
#if targetEnvironment(simulator)
        completion([
            "steps": 8500,
            "heartRate": 72,
            "distance": 5.4,
            "calories": 410,
            "sleep": 7.2
        ])
        return
#else
        guard HKHealthStore.isHealthDataAvailable() else {
            completion([
                "steps": 0,
                "heartRate": 0,
                "distance": 0,
                "calories": 0,
                "sleep": 0
            ])
            return
        }
        let dispatchGroup = DispatchGroup()
        var results: [String: Double] = [:]
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let types: [HKQuantityTypeIdentifier: String] = [
            .stepCount: "steps",
            .heartRate: "heartRate",
            .distanceWalkingRunning: "distance",
            .activeEnergyBurned: "calories"
        ]
        for (id, key) in types {
            dispatchGroup.enter()
            if let quantityType = HKObjectType.quantityType(forIdentifier: id) {
                let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: Date())
                let options: HKStatisticsOptions = (id == .heartRate) ? .discreteAverage : .cumulativeSum
                let query = HKStatisticsQuery(quantityType: quantityType, quantitySamplePredicate: predicate, options: options) { _, stats, _ in
                    if id == .heartRate, let avg = stats?.averageQuantity() {
                        let unit = HKUnit.count().unitDivided(by: .minute())
                        results[key] = avg.doubleValue(for: unit)
                    } else if let sum = stats?.sumQuantity() {
                        let unit: HKUnit
                        switch id {
                        case .distanceWalkingRunning:
                            unit = .meter()
                            results[key] = sum.doubleValue(for: unit) / 1000.0
                        case .activeEnergyBurned:
                            unit = .kilocalorie()
                            results[key] = sum.doubleValue(for: unit)
                        default:
                            unit = .count()
                            results[key] = sum.doubleValue(for: unit)
                        }
                    }
                    dispatchGroup.leave()
                }
                healthStore.execute(query)
            } else {
                dispatchGroup.leave()
            }
        }
        dispatchGroup.notify(queue: .main) {
            // Simulated sleep data (HealthKit stores it differently)
            results["sleep"] = 7.0
            completion(results)
        }
#endif
    }
}
