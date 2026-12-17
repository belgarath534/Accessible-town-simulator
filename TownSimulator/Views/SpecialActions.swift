import SwiftUI

/// What you can do inside a school, a shop or a park.
struct SpecialActions: View {
    @EnvironmentObject var store: GameStore
    let kind: BuildingKind

    var body: some View {
        if let g = store.game {
            switch kind {
            case .school: research(g)
            case .market: trading(g)
            case .park: festival(g)
            default: EmptyView()
            }
        }
    }

    @ViewBuilder
    private func research(_ g: GameState) -> some View {
        let info = g.info
        Section {
            if let job = g.researching {
                Text("Researching \(Social.researchName(job.id, info)). Done in \(g.days(job.daysLeft)).")
            }
            ForEach(ResearchID.allCases, id: \.self) { r in
                let cost = Social.researchCost(r)
                let problem = g.researchCheck(r)
                Button {
                    store.startResearch(r)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Social.researchName(r, info)).font(.headline)
                        Text(Social.researchAbout(r, info)).font(.subheadline)
                        Text(g.has(r) ? "Done." : "Costs \(cost.coins) \(info.coins), takes \(g.days(cost.days)).\(problem.map { " \($0)" } ?? "")")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("Research").accessibilityAddTraits(.isHeader)
        } footer: {
            Text("One project at a time. A \(info.building(.museum).name) and a \(info.building(.library).name) each make research a day faster.")
        }
    }

    @ViewBuilder
    private func trading(_ g: GameState) -> some View {
        let info = g.info
        Section {
            Text("\(g.tradesLeft) trades left today. Each \(info.building(.market).name) gives one trade a day.")
            ForEach(Trade.allCases, id: \.self) { t in
                Button(Social.tradeText(t, info).label) { store.trade(t) }
            }
        } header: {
            Text("Trade").accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private func festival(_ g: GameState) -> some View {
        let info = g.info
        Section {
            if g.festivalReadyIn > 0 {
                Text("Next festival possible in \(g.days(g.festivalReadyIn)).")
            } else {
                Button("Hold a festival, \(Social.festivalCost) \(info.coins)") { store.holdFestival() }
                    .accessibilityHint("Happiness goes up for 3 days, and every resident likes you a little more.")
            }
        } header: {
            Text("Festival").accessibilityAddTraits(.isHeader)
        }
    }
}
