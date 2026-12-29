import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        if let g = store.game {
            List {
                Section {
                    ForEach(AchievementID.allCases.filter { g.has($0) }) { a in
                        Text("\(a.title). \(a.about)")
                    }
                    if g.unlocked.isEmpty { Text(tr("None yet. Keep playing!")) }
                } header: {
                    Text(tr("Unlocked, \(g.unlocked.count)")).accessibilityAddTraits(.isHeader)
                }
                Section {
                    ForEach(AchievementID.allCases.filter { !g.has($0) }) { a in
                        Text("\(a.title). \(a.about)")
                    }
                } header: {
                    Text(tr("Still to get")).accessibilityAddTraits(.isHeader)
                }
            }
            .textCase(nil)
            .navigationTitle(tr("Achievements"))
        }
    }
}
