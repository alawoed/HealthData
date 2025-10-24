import Foundation
import HealthKit

class HealthDataManager {
    static let shared = HealthDataManager()
    private let healthStore = HKHealthStore()
    private let lastSyncKey = "HealthDataLastSyncDate"

    init() {}

    // MARK: - Last Sync Date Management
    func getLastSyncDate() -> Date? {
        return UserDefaults.standard.object(forKey: lastSyncKey) as? Date
    }

    func updateLastSyncDate() {
        UserDefaults.standard.set(Date(), forKey: lastSyncKey)
    }

    // MARK: - Request Authorization
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("❌ Health data not available on this device.")
            completion(false)
            return
        }

        let readTypes: Set = [
            HKQuantityType.quantityType(forIdentifier: .stepCount)!,
            HKQuantityType.quantityType(forIdentifier: .heartRate)!,
            HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!,
            HKObjectType.workoutType()
        ]

        healthStore.requestAuthorization(toShare: [], read: readTypes) { success, error in
            if let error = error {
                print("❌ HealthKit authorization error: \(error.localizedDescription)")
            }
            completion(success)
        }
    }

    // MARK: - Fetch Health Data
    func fetchHealthData(completion: @escaping ([String: Double]) -> Void) {
        var results: [String: Double] = [
            "steps": 0,
            "heartRate": 0,
            "distance": 0,
            "calories": 0,
            "sleep": 0
        ]

        let dispatchGroup = DispatchGroup()
        let startDate: Date
        if let lastSync = getLastSyncDate() {
            startDate = lastSync
        } else {
            startDate = Date.distantPast
        }
        let endDate = Date()
        print("Fetching health data from \(startDate) to \(endDate)")

        // Helper function for quantity-based data
        func fetchQuantitySum(for identifier: HKQuantityTypeIdentifier, unit: HKUnit, key: String) {
            guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else { return }
            dispatchGroup.enter()

            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictEndDate)
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, stats, _ in
                if let sum = stats?.sumQuantity() {
                    results[key] = sum.doubleValue(for: unit)
                }
                dispatchGroup.leave()
            }
            healthStore.execute(query)
        }

        // Steps, Distance, Calories
        fetchQuantitySum(for: .stepCount, unit: .count(), key: "steps")
        fetchQuantitySum(for: .distanceWalkingRunning, unit: .meter(), key: "distance")
        fetchQuantitySum(for: .activeEnergyBurned, unit: .kilocalorie(), key: "calories")

        // Heart Rate (average)
        if let heartType = HKQuantityType.quantityType(forIdentifier: .heartRate) {
            dispatchGroup.enter()
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictEndDate)
            let query = HKStatisticsQuery(quantityType: heartType, quantitySamplePredicate: predicate, options: .discreteAverage) { _, stats, _ in
                if let avg = stats?.averageQuantity() {
                    results["heartRate"] = avg.doubleValue(for: HKUnit(from: "count/min"))
                }
                dispatchGroup.leave()
            }
            healthStore.execute(query)
        }

        // Sleep (sum in hours)
        if let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            dispatchGroup.enter()
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictEndDate)
            let query = HKSampleQuery(sampleType: sleepType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                let total = samples?.compactMap { sample -> Double? in
                    guard let categorySample = sample as? HKCategorySample else { return nil }
                    if categorySample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue {
                        return categorySample.endDate.timeIntervalSince(categorySample.startDate)
                    }
                    return nil
                }.reduce(0, +) ?? 0
                results["sleep"] = total / 3600
                dispatchGroup.leave()
            }
            healthStore.execute(query)
        }

        dispatchGroup.notify(queue: .main) {
            self.updateLastSyncDate()
            completion(results)
        }
    }

    // MARK: - Workout Model
    struct Workout: Identifiable {
        let id = UUID()
        let type: String
        let duration: Double
        let distance: Double
        let energy: Double
        let startDate: Date
        let endDate: Date
    }

    // MARK: - Fetch Workouts
    func fetchWorkouts(completion: @escaping ([Workout]) -> Void) {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("❌ Health data not available on this device.")
            completion([])
            return
        }

        let workoutType = HKObjectType.workoutType()
        let startDate: Date
        if let lastSync = getLastSyncDate() {
            startDate = lastSync
        } else {
            startDate = Date.distantPast
        }
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictEndDate)

        let query = HKSampleQuery(sampleType: workoutType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]) { _, samples, error in
            if let error = error {
                print("❌ Failed to fetch workouts: \(error.localizedDescription)")
                completion([])
                return
            }

            let workouts: [Workout] = samples?.compactMap { sample in
                guard let workout = sample as? HKWorkout else { return nil }
                let energyBurned = workout.statistics(for: HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!)?
                    .sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0
                return Workout(
                    type: workout.workoutActivityType.name,
                    duration: workout.duration / 60, // in minutes
                    distance: workout.totalDistance?.doubleValue(for: HKUnit.meterUnit(with: .kilo)) ?? 0,
                    energy: energyBurned,
                    startDate: workout.startDate,
                    endDate: workout.endDate
                )
            } ?? []

            DispatchQueue.main.async {
                self.updateLastSyncDate()
                completion(workouts)
            }
        }

        healthStore.execute(query)
    }
}

extension HKWorkoutActivityType {
    var name: String {
        switch self {
        case .running: return "Running"
        case .walking: return "Walking"
        case .cycling: return "Cycling"
        case .swimming: return "Swimming"
        case .yoga: return "Yoga"
        case .traditionalStrengthTraining: return "Strength Training"
        case .highIntensityIntervalTraining: return "HIIT"
        default: return "Other"
        }
    }
}
