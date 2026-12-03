import Foundation
import HealthKit

/// Apple Health: saves workouts and body weight, reads weight.
final class HealthService {
    static let shared = HealthService()
    private let store = HKHealthStore()

    var available: Bool { HKHealthStore.isHealthDataAvailable() }

    private var shareTypes: Set<HKSampleType> {
        [HKObjectType.workoutType(), HKQuantityType(.bodyMass), HKQuantityType(.activeEnergyBurned)]
    }
    private var readTypes: Set<HKObjectType> {
        [HKQuantityType(.bodyMass), HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned), HKObjectType.workoutType()]
    }

    func requestAccess() async -> Bool {
        guard available else { return false }
        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
            return store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
        } catch {
            return false
        }
    }

    /// Saves a finished gym session as a Traditional Strength Training workout.
    func saveWorkout(_ s: Session) async -> Bool {
        guard available, let end = s.end, end > s.start else { return false }
        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())
        do {
            try await builder.beginCollection(at: s.start)
            // A rough estimate so the workout counts towards your Move ring: about 5 kcal a minute of lifting.
            let minutes = end.timeIntervalSince(s.start) / 60
            let kcal = HKQuantity(unit: .kilocalorie(), doubleValue: max(10, minutes * 5))
            let energy = HKQuantitySample(type: HKQuantityType(.activeEnergyBurned), quantity: kcal, start: s.start, end: end)
            try await builder.addSamples([energy])
            try await builder.addMetadata([
                HKMetadataKeyWorkoutBrandName: "Gym Week",
                "GymWeekTitle": s.title,
                "GymWeekSets": s.setCount,
                "GymWeekVolumeKg": Int(s.volumeKg)
            ])
            try await builder.endCollection(at: end)
            _ = try await builder.finishWorkout()
            return true
        } catch {
            return false
        }
    }

    func saveWeight(kg: Double, date: Date) async {
        guard available else { return }
        let q = HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg)
        let sample = HKQuantitySample(type: HKQuantityType(.bodyMass), quantity: q, start: date, end: date)
        try? await store.save(sample)
    }

    /// Your most recent weight in Apple Health, e.g. from smart scales.
    func latestWeight() async -> (kg: Double, date: Date)? {
        guard available else { return nil }
        return await withCheckedContinuation { cont in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let q = HKSampleQuery(sampleType: HKQuantityType(.bodyMass), predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                if let s = samples?.first as? HKQuantitySample {
                    cont.resume(returning: (s.quantity.doubleValue(for: .gramUnit(with: .kilo)), s.endDate))
                } else {
                    cont.resume(returning: nil)
                }
            }
            store.execute(q)
        }
    }
}
