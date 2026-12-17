import SwiftUI

struct CreditsView: View {
    private let songs: [(world: String, title: String)] = [
        ("Menu", "Carpe Diem"),
        ("Farm Village", "Cattails"),
        ("Space Colony", "Space 1990"),
        ("Big City", "Shaving Mirror"),
        ("Big City", "Wepa"),
        ("Underwater City", "Dream Culture"),
        ("Haunted Village", "Ghost Dance"),
        ("Parties", "Paradise Found"),
    ]

    var body: some View {
        List {
            Section {
                ForEach(songs, id: \.title) { song in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(song.world).font(.headline)
                        Text("\u{201C}\(song.title)\u{201D} by Kevin MacLeod (incompetech.com)").font(.subheadline)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("Licensed under Creative Commons: By Attribution 4.0 License.")
                Link("Read the license", destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!)
                Link("Visit incompetech.com", destination: URL(string: "https://incompetech.com")!)
            } header: {
                Text("Music").accessibilityAddTraits(.isHeader)
            }
            Section {
                Text("Sound effects were made just for Accessible Town Simulator.")
                Text("Building and weather sounds: Joseph SARDIN, BigSoundBank.com.")
                Link("Visit BigSoundBank.com", destination: URL(string: "https://bigsoundbank.com")!)
            } header: {
                Text("Sound effects").accessibilityAddTraits(.isHeader)
            }
        }
        .textCase(nil)
        .navigationTitle("Credits")
    }
}
