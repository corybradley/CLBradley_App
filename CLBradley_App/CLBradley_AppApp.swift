//
//  CLBradley_AppApp.swift
//  CLBradley_App
//
//  Created by Cory Bradley on 3/16/26.
//

import SwiftUI
import SwiftData

@main
struct CLBradley_AppApp: App {

    /// The on-device database. Every model type the app stores is listed here.
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: Artwork.self, ArtworkSection.self, ProgressShot.self, Project.self
            )
        } catch {
            // Without a database the app can't show anything, so stop with a clear message.
            fatalError("Could not open the SwiftData database: \(error)")
        }

        // First launch only: import the V 2.0 artwork. Does nothing afterwards.
        SeedMigration.runIfNeeded(context: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        // Makes the database available to every view (@Query, @Environment(\.modelContext)).
        .modelContainer(container)
    }
}
