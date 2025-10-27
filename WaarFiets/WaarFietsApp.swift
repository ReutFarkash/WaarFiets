//
//  WaarFietsApp.swift
//  WaarFiets
//
//  Created by Reut Farkash on 27/10/2025.
//

import SwiftUI
import CoreData

@main
struct WaarFietsApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
