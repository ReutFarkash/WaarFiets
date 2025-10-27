//
//  HealthKitManager.swift
//  WaarFiets
//
//  Created by Reut Farkash on 27/10/2025.
//


import Foundation
import HealthKit
import CoreData
import CoreLocation

class HealthKitManager {
    
    private let healthStore = HKHealthStore()
    private let persistenceContainer: NSPersistentContainer
    private let locationManager = LocationManager()

    init(persistenceContainer: NSPersistentContainer) {
        self.persistenceContainer = persistenceContainer
    }

    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("HealthKit is not available on this device.")
            return
        }

        // We only need to read workout data.
        let typesToRead: Set = [
            HKObjectType.workoutType()
        ]

        healthStore.requestAuthorization(toShare: nil, read: typesToRead) { (success, error) in
            if let error = error {
                print("Error requesting HealthKit authorization: \(error.localizedDescription)")
                return
            }
            
            if success {
                print("HealthKit authorization successful.")
                self.setUpWorkoutObserver()
            } else {
                print("HealthKit authorization denied.")
            }
        }
    }

    private func setUpWorkoutObserver() {
        let query = HKObserverQuery(sampleType: .workoutType(), predicate: nil) { (query, completionHandler, error) in
            if let error = error {
                print("Observer query failed: \(error.localizedDescription)")
                completionHandler()
                return
            }
            
            print("Observer query fired. Fetching latest workout...")
            self.fetchLatestCyclingWorkout(completion: completionHandler)
        }

        healthStore.execute(query)
        
        // This enables the query to receive updates in the background.
        healthStore.enableBackgroundDelivery(for: .workoutType(), frequency: .immediate) { (success, error) in
            if success {
                print("Background delivery enabled for workouts.")
            } else if let error = error {
                print("Failed to enable background delivery: \(error.localizedDescription)")
            }
        }
    }

    private func fetchLatestCyclingWorkout(completion: @escaping () -> Void) {
        // We want the most recent workout that ended in the last 5 minutes.
        let fiveMinutesAgo = Date(timeIntervalSinceNow: -5 * 60)
        let predicate = HKQuery.predicateForWorkouts(with: .cycling)
        let endDatePredicate = HKQuery.predicateForSamples(withStart: fiveMinutesAgo, end: nil, options: .strictEndDate)
        let compoundPredicate = NSCompoundPredicate(andPredicateWithSubpredicates: [predicate, endDatePredicate])
        
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        let query = HKSampleQuery(sampleType: .workoutType(), predicate: compoundPredicate, limit: 1, sortDescriptors: [sortDescriptor]) { (query, samples, error) in
            
            defer {
                // We must call the completion handler to acknowledge the background update.
                completion()
            }
            
            if let error = error {
                print("Failed to fetch workouts: \(error.localizedDescription)")
                return
            }
            
            guard let workout = samples?.first as? HKWorkout else {
                print("No recent cycling workout found.")
                return
            }
            
            print("Found recent cycling workout: \(workout.uuid). Saving location.")
            self.saveBikeLocation()
        }
        
        healthStore.execute(query)
    }

    private func saveBikeLocation() {
        locationManager.requestLocation { result in
            switch result {
            case .success(let location):
                // We need to save this on a background context.
                let context = self.persistenceContainer.newBackgroundContext()
                context.perform {
                    let newItem = Item(context: context)
                    newItem.timestamp = Date()
                    newItem.latitude = location.coordinate.latitude
                    newItem.longitude = location.coordinate.longitude
                    
                    do {
                        try context.save()
                        print("Successfully saved location from workout.")
                    } catch {
                        print("Failed to save location from workout: \(error.localizedDescription)")
                    }
                }
            case .failure(let error):
                print("Could not get location for workout: \(error.localizedDescription)")
            }
        }
    }
}
