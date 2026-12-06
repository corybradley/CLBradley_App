//
//  ArtworkImageView.swift
//  CLBradley_App
//
//  Shows an image saved by ImageStore, or a gray placeholder
//  if the file is missing (same placeholder as V 2.0).
//

import SwiftUI

struct ArtworkImageView: View {
    /// File name from the model, e.g. artwork.thumbnailFilename
    let filename: String
    var folder: ImageStore.Folder = .artwork

    var body: some View {
        if let uiImage = ImageStore.loadImage(filename, in: folder) {
            Image(uiImage: uiImage)
                .resizable()
        } else {
            Rectangle()
                .fill(Color(.systemGray6))
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(Color(.systemGray4))
                        .font(.title2)
                )
        }
    }
}
