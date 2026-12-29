import SwiftUI

struct CreditsView: View {
    private let songs: [(world: String, title: String)] = [
        (tr("Menu"), tr("Carpe Diem")),
        (tr("Farm Village"), tr("Cattails")),
        (tr("Space Colony"), tr("Space 1990")),
        (tr("Big City"), tr("Shaving Mirror")),
        (tr("Big City"), tr("Wepa")),
        (tr("Underwater City"), tr("Dream Culture")),
        (tr("Haunted Village"), tr("Ghost Dance")),
        (tr("Parties"), tr("Paradise Found")),
    ]

    var body: some View {
        List {
            Section {
                ForEach(songs, id: \.title) { song in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(song.world).font(.headline)
                        Text(tr("\u{201C}\(song.title)\u{201D} by Kevin MacLeod (incompetech.com)")).font(.subheadline)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(tr("Licensed under Creative Commons: By Attribution 4.0 License."))
                Link(tr("Read the license"), destination: URL(string: tr("https://creativecommons.org/licenses/by/4.0/"))!)
                Link(tr("Visit incompetech.com"), destination: URL(string: tr("https://incompetech.com"))!)
            } header: {
                Text(tr("Music")).accessibilityAddTraits(.isHeader)
            }
            Section {
                Text(tr("Sound effects were made just for Accessible Town Simulator."))
                Text(tr("Building and weather sounds: Joseph SARDIN, BigSoundBank.com."))
                Link(tr("Visit BigSoundBank.com"), destination: URL(string: tr("https://bigsoundbank.com"))!)
            } header: {
                Text(tr("Sound effects")).accessibilityAddTraits(.isHeader)
            }
        }
        .textCase(nil)
        .navigationTitle(tr("Credits"))
    }
}
