//
//  ContentView.swift
//  WaarFiets
//
//  Created by Reut Farkash on 24/10/2025.
//

import SwiftUI
import CoreData
import CoreLocation

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var locationManager = LocationManager()
    
    @State private var showingLocationErrorAlert = false
    @State private var locationError: Error?

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Item.timestamp, ascending: true)],
        animation: .default)
    private var items: FetchedResults<Item>

    var body: some View {
        NavigationView {
            List {
                ForEach(items) { item in
                    NavigationLink {
                        VStack(spacing: 8) {
                            if let timestamp = item.timestamp {
                                Text("Logged at: \(timestamp, formatter: itemFormatter)")
                            }
                            Text("Latitude: \(item.latitude)")
                            Text("Longitude: \(item.longitude)")
                        }
                        .navigationTitle("Location Details")
                    } label: {
                        VStack(alignment: .leading) {
                            if let timestamp = item.timestamp {
                                Text(timestamp, formatter: itemFormatter)
                            }
                            Text("Lat: \(item.latitude, specifier: "%.4f"), Lon: \(item.longitude, specifier: "%.4f")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .onDelete(perform: deleteItems)
            }
            .navigationTitle("Bike Locations")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
                ToolbarItem {
                    Button(action: addItem) {
                        Label("Add Location", systemImage: "plus")
                    }
                }
            }
            Text("Select a location")
        }
        .alert("Could Not Find Location", isPresented: $showingLocationErrorAlert) {
            Button("OK") { }
        } message: {
            Text(locationError?.localizedDescription ?? "An unknown error occurred trying to find your location.")
        }
    }

    private func addItem() {
        locationManager.requestLocation { result in
            switch result {
            case .success(let location):
                withAnimation {
                    let newItem = Item(context: viewContext)
                    newItem.timestamp = Date()
                    newItem.latitude = location.coordinate.latitude
                    newItem.longitude = location.coordinate.longitude

                    do {
                        try viewContext.save()
                    } catch {
                        // Replace this implementation with code to handle the error appropriately.
                        let nsError = error as NSError
                        fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
                    }
                }
            case .failure(let error):
                self.locationError = error
                self.showingLocationErrorAlert = true
            }
        }
    }

    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            offsets.map { items[$0] }.forEach(viewContext.delete)

            do {
                try viewContext.save()
            } catch {
                // Replace this implementation with code to handle the error appropriately.
                let nsError = error as NSError
                fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
}

private let itemFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .short
    formatter.timeStyle = .medium
    return formatter
}()

#Preview {
    ContentView().environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
