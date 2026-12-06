//
//  SeedMigration.swift
//  CLBradley_App
//
//  One-time import of the V 2.0 artwork into SwiftData + ImageStore.
//
//  Runs on first launch only:
//  • If the database already has artwork, it does nothing.
//  • Once it succeeds, it saves a flag so it never runs again —
//    even if you later delete every painting from the app.
//
//  The original image files come from the asset catalog as "data sets"
//  (not image sets), so we get the exact original bytes with
//  NSDataAsset — nothing is re-encoded.
//

import Foundation
import SwiftData
import UIKit

enum SeedMigration {

    /// The UserDefaults key that remembers the import already happened.
    private static let didSeedKey = "didRunInitialSeedMigration"

    /// One V 2.0 painting, as it appeared in the old ArtworkStore.
    private struct SeedWork {
        let title: String
        let medium: String
        let heightInches: Double?
        let widthInches: Double?
        let year: Int
        let assetName: String        // data set name in Assets.xcassets
        let section: String
        let isFeatured: Bool         // was "isNewest"
        let isPrivateCollection: Bool
    }

    /// Gallery sections, in display order.
    private static let sectionNames = ["Apotheosis", "Arcade", "Archives"]

    /// The 6 V 2.0 paintings, in their original order.
    /// Sizes are height × width (e.g. "53 × 40 in" → 53 high, 40 wide).
    private static let works: [SeedWork] = [
        SeedWork(title: "Brook'a'lyn", medium: "Oil on board", heightInches: 53, widthInches: 40,
                 year: 2020, assetName: "brooklyn", section: "Archives",
                 isFeatured: true, isPrivateCollection: true),
        SeedWork(title: "King Cashus", medium: "Oil on wood", heightInches: nil, widthInches: nil,
                 year: 2017, assetName: "still_waters", section: "Archives",
                 isFeatured: true, isPrivateCollection: true),
        SeedWork(title: "Apabo", medium: "Oil on board", heightInches: 55, widthInches: 40,
                 year: 2024, assetName: "apollo", section: "Archives",
                 isFeatured: true, isPrivateCollection: true),
        SeedWork(title: "DJ Commission", medium: "Oil on board", heightInches: 16, widthInches: 24,
                 year: 2025, assetName: "morning_light", section: "Archives",
                 isFeatured: false, isPrivateCollection: false),
        SeedWork(title: "Stained Glass Study", medium: "Oil on board", heightInches: 30, widthInches: 30,
                 year: 2025, assetName: "golden_hour", section: "Apotheosis",
                 isFeatured: false, isPrivateCollection: false),
        SeedWork(title: "Stained Glass Study 2", medium: "Oil on board", heightInches: 30, widthInches: 30,
                 year: 2025, assetName: "autumn_study", section: "Apotheosis",
                 isFeatured: false, isPrivateCollection: false),
    ]

    /// Call once at app launch.
    static func runIfNeeded(context: ModelContext) {
        let defaults = UserDefaults.standard

        // Already done before? Stop.
        if defaults.bool(forKey: didSeedKey) { return }

        // Database already has artwork? Mark as done and stop.
        let existingCount = (try? context.fetchCount(FetchDescriptor<Artwork>())) ?? 0
        if existingCount > 0 {
            defaults.set(true, forKey: didSeedKey)
            return
        }

        // 1) Create the sections.
        var sectionsByName: [String: ArtworkSection] = [:]
        for (index, name) in sectionNames.enumerated() {
            let section = ArtworkSection(name: name, sortOrder: index)
            context.insert(section)
            sectionsByName[name] = section
        }

        // 2) Create each artwork and copy its image into ImageStore.
        for (index, work) in works.enumerated() {
            guard let asset = NSDataAsset(name: work.assetName) else {
                print("SeedMigration: missing data set '\(work.assetName)' — skipped")
                continue
            }

            do {
                let files = try ImageStore.saveImage(asset.data, in: .artwork)

                let artwork = Artwork(
                    title: work.title,
                    year: work.year,
                    medium: work.medium,
                    widthInches: work.widthInches,
                    heightInches: work.heightInches,
                    status: work.isPrivateCollection ? .privateCollection : .notForSale,
                    isFeatured: work.isFeatured,
                    sortOrder: index,
                    imageFilename: files.imageFilename,
                    thumbnailFilename: files.thumbnailFilename
                )
                context.insert(artwork)
                artwork.section = sectionsByName[work.section]
            } catch {
                print("SeedMigration: could not save image for '\(work.title)': \(error)")
            }
        }

        // 3) Save to disk. Only set the "done" flag if saving worked,
        //    so a failed import gets another try next launch.
        do {
            try context.save()
            defaults.set(true, forKey: didSeedKey)
        } catch {
            print("SeedMigration: save failed: \(error)")
        }
    }
}
