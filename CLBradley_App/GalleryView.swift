//
//  GalleryView.swift
//  CLBradley_App
//
//  Created by Cory Bradley on 3/16/26.
//

import SwiftUI
import SwiftData

struct GalleryView: View {
    /// Every painting from the on-device database, in gallery order.
    /// @Query re-draws this view automatically when the data changes.
    @Query(sort: \Artwork.sortOrder) private var artworks: [Artwork]

    /// Paintings marked "featured" appear in the Newest Works row.
    private var newest: [Artwork] {
        artworks.filter(\.isFeatured)
    }

    @State private var selectedArtwork: Artwork? = nil

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if !newest.isEmpty {
                            SectionLabel("Newest Works")
                                .padding(.horizontal, 16)
                                .padding(.top, 24)
                                .padding(.bottom, 14)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(newest) { artwork in
                                        NewestCard(artwork: artwork)
                                            .onTapGesture { selectedArtwork = artwork }
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.bottom, 28)
                            }
                        }

                        SectionLabel("All Works")
                            .padding(.horizontal, 16)
                            .padding(.bottom, 14)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(artworks) { artwork in
                                GridTile(artwork: artwork)
                                    .onTapGesture { selectedArtwork = artwork }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 100)
                    }
                }
                .background(Color(.systemBackground))
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text("C . L . B R A D L E Y")
                            .font(.custom("CLBRADLEY", size: 32))
                            .tracking(3)
                            .foregroundColor(.primary)
                    }

                }
                .navigationBarTitleDisplayMode(.inline)
            }

            if let artwork = selectedArtwork {
                ArtworkDetailView(
                    artwork: artwork,
                    allArtworks: artworks,
                    onDismiss: {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            selectedArtwork = nil
                        }
                    }
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: selectedArtwork != nil)
    }
}

// MARK: - Section label

private struct SectionLabel: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .regular))
            .tracking(3)
            .foregroundColor(Color(.systemGray2))
    }
}

// MARK: - Newest Works Card

private struct NewestCard: View {
    let artwork: Artwork

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ArtworkImageView(filename: artwork.thumbnailFilename)
                .scaledToFill()
                .frame(width: 260, height: 320)
                .clipped()

            Text(artwork.title)
                .font(.headline)
                .foregroundStyle(Color.primary)

            Text(artwork.mediumAndSize)
                .font(.caption)
                .foregroundStyle(Color(white: 0.3))

            Text(String(artwork.year))
                .font(.caption)
                .foregroundStyle(Color(white: 0.3))
        }
        .frame(width: 260)
        .contentShape(Rectangle())
    }
}

// MARK: - Grid Tile

private struct GridTile: View {
    let artwork: Artwork

    var body: some View {
        Color.clear
            .aspectRatio(4/5, contentMode: .fill)
            .overlay(
                ArtworkImageView(filename: artwork.thumbnailFilename)
                    .scaledToFill()
            )
            .clipped()
            .contentShape(Rectangle())
    }
}

#Preview {
    GalleryView()
        .modelContainer(for: [Artwork.self, ArtworkSection.self], inMemory: true)
}
