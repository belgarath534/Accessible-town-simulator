import SwiftUI

/// The tabs you manage your town with. A two-finger double-tap (VoiceOver's magic tap) ends the day from anywhere.
struct GameView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        TabView(selection: $store.selectedTab) {
            TownTab()
                .tabItem { Label("Town", systemImage: "house.and.flag") }
                .tag(GameStore.Tab.town)
            BuildTab()
                .tabItem { Label("Build", systemImage: "hammer") }
                .tag(GameStore.Tab.build)
            BuildingsTab()
                .tabItem { Label("Buildings", systemImage: "building.2") }
                .tag(GameStore.Tab.buildings)
            PeopleTab()
                .tabItem { Label("People", systemImage: "person.2") }
                .tag(GameStore.Tab.people)
            VehiclesTab()
                .tabItem { Label("Vehicles", systemImage: "car") }
                .tag(GameStore.Tab.vehicles)
        }
        .sheet(isPresented: $store.showPlea) { PleaView() }
        // A second sheet needs its own view, or SwiftUI only shows one of them.
        .background(EmptyView().sheet(isPresented: $store.showDisaster) { DisasterView() })
    }
}

/// The "End day" button that sits at the top of every tab.
struct EndDayToolbar: ViewModifier {
    @EnvironmentObject var store: GameStore

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.endDay()
                    } label: {
                        Label("End day \(store.game?.day ?? 1)", systemImage: "moon.zzz")
                            .labelStyle(.titleAndIcon)
                    }
                    .accessibilityLabel("End day \(store.game?.day ?? 1)")
                }
            }
            .accessibilityAction(.magicTap) { store.endDay() }
    }
}

extension View {
    func endDayToolbar() -> some View { modifier(EndDayToolbar()) }
}
