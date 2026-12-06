//
//  Models.swift
//  CLBradley_App
//
//  The SwiftData models — the on-device database that is now the
//  single source of truth for all artwork.
//
//  How SwiftData works, in one paragraph:
//  Any class marked `@Model` becomes a database table. Each instance is a
//  row, each `var` is a column. Views read rows with `@Query`, and they
//  re-draw automatically whenever the data changes. No ObservableObject
//  or Combine needed.
//
//  Note: some fields aren't used yet (status, story, color adjustments,
//  cutouts, progress shots, projects). They're included now so future
//  features don't need a database migration.
//

import Foundation
import SwiftData

// MARK: - Enums

/// Sale status of a painting.
/// Stored as a String in the database, so it's readable and safe to extend.
enum ArtworkStatus: String, Codable, CaseIterable {
    case available
    case sold
    case privateCollection
    case notForSale
}

/// How the painting is cut out from its photo background.
enum CutoutMode: String, Codable, CaseIterable {
    case none      // show the full photo
    case circle    // circular crop (for round paintings)
    case subject   // AI subject lift (background removed)
}

// MARK: - Artwork

@Model
final class Artwork {
    /// Stable unique ID (handy for sharing, file names, etc.)
    var id: UUID = UUID()

    // Basic info
    var title: String = ""
    var year: Int = 0
    var medium: String = ""

    /// Size in inches. Optional because some works have no recorded size.
    /// Displayed as "height × width in" (art-world convention).
    var widthInches: Double?
    var heightInches: Double?

    /// Which gallery section this painting belongs to (Apotheosis, Arcade, Archives).
    /// The other side of this link is `ArtworkSection.artworks`.
    var section: ArtworkSection?

    var status: ArtworkStatus = ArtworkStatus.notForSale
    var story: String?

    /// true = shows in the "Newest Works" row.
    var isFeatured: Bool = false

    /// Position in the gallery (lower numbers show first).
    var sortOrder: Int = 0
    var dateAdded: Date = Date()

    /// File names inside Application Support/Artwork (see ImageStore).
    var imageFilename: String = ""
    var thumbnailFilename: String = ""

    // Color adjustments — the defaults below mean "no change".
    var exposure: Double = 0.0     // in stops; 0 = unchanged
    var contrast: Double = 1.0     // multiplier; 1 = unchanged
    var saturation: Double = 1.0   // multiplier; 1 = unchanged
    var vibrance: Double = 0.0     // 0 = unchanged
    var warmth: Double = 0.0       // 0 = unchanged; + warmer, − cooler

    // Cutout settings
    var cutoutMode: CutoutMode = CutoutMode.none
    /// Circle crop, as fractions of the image (0...1). nil = not set.
    var circleCenterX: Double?
    var circleCenterY: Double?
    var circleRadius: Double?
    /// File name of the saved cutout image (if any).
    var cutoutFilename: String?

    /// In-progress photos. Deleting the artwork deletes its progress shots too.
    /// SwiftData doesn't keep array order, so use `orderedProgressShots`.
    @Relationship(deleteRule: .cascade, inverse: \ProgressShot.artwork)
    var progressShots: [ProgressShot] = []

    init(
        title: String,
        year: Int,
        medium: String,
        widthInches: Double? = nil,
        heightInches: Double? = nil,
        status: ArtworkStatus = .notForSale,
        isFeatured: Bool = false,
        sortOrder: Int = 0,
        imageFilename: String = "",
        thumbnailFilename: String = ""
    ) {
        self.title = title
        self.year = year
        self.medium = medium
        self.widthInches = widthInches
        self.heightInches = heightInches
        self.status = status
        self.isFeatured = isFeatured
        self.sortOrder = sortOrder
        self.imageFilename = imageFilename
        self.thumbnailFilename = thumbnailFilename
    }

    // MARK: Display helpers (not stored in the database)

    /// Progress shots sorted by their sortOrder.
    var orderedProgressShots: [ProgressShot] {
        progressShots.sorted { $0.sortOrder < $1.sortOrder }
    }

    /// e.g. "53 × 40 in", or "" when no size is recorded.
    var sizeText: String {
        guard let height = heightInches, let width = widthInches else { return "" }
        return "\(Self.format(height)) × \(Self.format(width)) in"
    }

    /// e.g. "Oil on board · 53 × 40 in" (same text the app showed in V 2.0).
    var mediumAndSize: String {
        "\(medium) · \(sizeText)"
    }

    /// Text shown under the year on the detail screen, or nil for nothing.
    var collectionText: String? {
        status == .privateCollection ? "Private Collection" : nil
    }

    /// Shows 53.0 as "53" but 24.5 as "24.5".
    private static func format(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(value)
    }
}

// MARK: - Section

/// A gallery section (Apotheosis, Arcade, Archives).
///
/// Named `ArtworkSection` rather than `Section` because SwiftUI already has
/// a `Section` view (used in Forms and Lists). Reusing that name would
/// break any future screen that uses SwiftUI's Section.
@Model
final class ArtworkSection {
    var name: String = ""
    var sortOrder: Int = 0

    /// All paintings in this section. If a section is deleted, its
    /// paintings stay — they just lose their section (the default rule).
    var artworks: [Artwork] = []

    init(name: String, sortOrder: Int) {
        self.name = name
        self.sortOrder = sortOrder
    }
}

// MARK: - Progress Shot

/// A work-in-progress photo of a painting.
@Model
final class ProgressShot {
    var imageFilename: String = ""
    var thumbnailFilename: String = ""
    var caption: String?
    var sortOrder: Int = 0

    /// The painting this shot belongs to.
    var artwork: Artwork?

    init(imageFilename: String, thumbnailFilename: String, caption: String? = nil, sortOrder: Int = 0) {
        self.imageFilename = imageFilename
        self.thumbnailFilename = thumbnailFilename
        self.caption = caption
        self.sortOrder = sortOrder
    }
}

// MARK: - Project

/// A PDF project (e.g. a commission proposal or a zine).
/// Files live in Application Support/Projects.
@Model
final class Project {
    var title: String = ""
    var subtitle: String?
    var pdfFilename: String = ""
    var coverFilename: String?
    var sortOrder: Int = 0
    var dateAdded: Date = Date()

    init(title: String, subtitle: String? = nil, pdfFilename: String,
         coverFilename: String? = nil, sortOrder: Int = 0) {
        self.title = title
        self.subtitle = subtitle
        self.pdfFilename = pdfFilename
        self.coverFilename = coverFilename
        self.sortOrder = sortOrder
    }
}
