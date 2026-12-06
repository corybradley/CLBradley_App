//
//  ImageStore.swift
//  CLBradley_App
//
//  Saves and loads image files on the phone.
//
//  Where files live:
//    Application Support/Artwork   – painting images + thumbnails
//    Application Support/Progress  – progress shots + thumbnails
//    Application Support/Projects  – PDFs + covers
//
//  Color accuracy (fixes the washed-out look from V 2.0):
//  • Originals are written byte-for-byte — never re-encoded to JPEG — so
//    their color profile (e.g. Display P3) stays exactly as it was.
//  • Thumbnails are made with ImageIO, which keeps the color profile.
//
//  The database only stores file *names*; this helper turns a name into
//  a full path, so the app keeps working even if iOS moves the app folder.
//

import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

enum ImageStore {

    /// The three storage folders.
    enum Folder: String {
        case artwork = "Artwork"
        case progress = "Progress"
        case projects = "Projects"
    }

    /// Longest side of a thumbnail, in pixels.
    /// 1400 px is plenty sharp for the grid tiles and the Newest Works cards.
    static let thumbnailMaxPixels = 1400

    // MARK: - Folders

    /// Full path to one of the storage folders. Creates it if needed.
    static func folderURL(_ folder: Folder) -> URL {
        let base = URL.applicationSupportDirectory
        let url = base.appending(path: folder.rawValue, directoryHint: .isDirectory)
        // Safe to call every time — does nothing if the folder exists.
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Full path for a file name inside a folder.
    static func fileURL(_ filename: String, in folder: Folder) -> URL {
        folderURL(folder).appending(path: filename)
    }

    // MARK: - Saving

    /// Saves an image exactly as given, plus a thumbnail.
    /// Returns the two new file names (store these on the model).
    static func saveImage(_ data: Data, in folder: Folder) throws
        -> (imageFilename: String, thumbnailFilename: String)
    {
        // Ask ImageIO what kind of image this is (JPEG, PNG, HEIC…).
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let typeID = CGImageSourceGetType(source) as String?
        else {
            throw ImageStoreError.notAnImage
        }

        // Pick a matching file extension, e.g. "jpeg" or "png".
        let ext = UTType(typeID)?.preferredFilenameExtension ?? "img"

        // A random, unique base name, e.g. "3F2A…".
        let baseName = UUID().uuidString
        let imageFilename = "\(baseName).\(ext)"
        let thumbnailFilename = "\(baseName)_thumb.\(ext)"

        // 1) Original: write the bytes exactly as they came in.
        try data.write(to: fileURL(imageFilename, in: folder), options: .atomic)

        // 2) Thumbnail: a smaller copy, same file type, same color profile.
        try writeThumbnail(from: source, typeID: typeID,
                           to: fileURL(thumbnailFilename, in: folder))

        return (imageFilename, thumbnailFilename)
    }

    /// Makes a downsized copy using ImageIO.
    /// The color profile travels with the CGImage and is embedded in the new file.
    private static func writeThumbnail(from source: CGImageSource, typeID: String, to url: URL) throws {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,  // respect photo rotation
            kCGImageSourceThumbnailMaxPixelSize: thumbnailMaxPixels
        ]
        guard let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw ImageStoreError.thumbnailFailed
        }

        // Same file type as the original (keeps PNG transparency, for example).
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, typeID as CFString, 1, nil) else {
            throw ImageStoreError.thumbnailFailed
        }
        let writeOptions: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.9]
        CGImageDestinationAddImage(destination, thumb, writeOptions as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw ImageStoreError.thumbnailFailed
        }
    }

    // MARK: - Loading

    /// Recently loaded images, kept in memory so scrolling stays smooth.
    /// iOS empties this automatically if memory runs low.
    private static let cache = NSCache<NSString, UIImage>()

    /// Loads an image by file name. Returns nil if the file is missing.
    static func loadImage(_ filename: String, in folder: Folder = .artwork) -> UIImage? {
        guard !filename.isEmpty else { return nil }
        let key = "\(folder.rawValue)/\(filename)" as NSString
        if let cached = cache.object(forKey: key) { return cached }

        // UIImage(contentsOfFile:) keeps the file's color profile.
        guard let image = UIImage(contentsOfFile: fileURL(filename, in: folder).path) else {
            return nil
        }
        cache.setObject(image, forKey: key)
        return image
    }

    // MARK: - Deleting

    /// Removes a file (does nothing if it's already gone).
    static func deleteFile(_ filename: String?, in folder: Folder) {
        guard let filename, !filename.isEmpty else { return }
        try? FileManager.default.removeItem(at: fileURL(filename, in: folder))
        cache.removeObject(forKey: "\(folder.rawValue)/\(filename)" as NSString)
    }
}

enum ImageStoreError: Error {
    case notAnImage
    case thumbnailFailed
}
