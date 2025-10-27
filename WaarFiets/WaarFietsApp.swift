//
//  WaarFietsApp.swift
//  WaarFiets
//
//  Created by Reut Farkash on 24/10/2025.
//

import SwiftUI
import CoreData

@main
struct WaarFietsApp: App {
    let persistenceController = PersistenceController.shared
    private let healthKitManager: HealthKitManager

    init() {
        let container = persistenceController.container
        healthKitManager = HealthKitManager(persistenceContainer: container)
        healthKitManager.requestAuthorization()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
