import SwiftUI

/// The tabs you manage your town with. A two-finger double-tap (VoiceOver's magic tap) ends the day from anywhere.
struct GameView: View {
    @EnvironmentObject var store: GameStore

    var body: some View {
        TabView(selection: $store.selectedTab) {
            TownTab()
                .tabItem { Label("Town", systemImage: "house.and.flag") }
                .tag(GameStore.Tab.town)
            TownHallTab()
                .tabItem { Label("Town Hall", systemImage: "building.columns") }
                .tag(GameStore.Tab.hall)
            PeopleTab()
                .tabItem { Label("People", systemImage: "person.2") }
                .tag(GameStore.Tab.people)
            HomeTab()
                .tabItem { Label("Home", systemImage: "house") }
                .tag(GameStore.Tab.home)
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
