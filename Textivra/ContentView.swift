import SwiftUI

enum SectionTab: String, CaseIterable {
    case home = "Home", wardrobe = "Wardrobe", give = "Give back", history = "History"
    var icon: String {
        switch self {
        case .home: "house"
        case .wardrobe: "hanger"
        case .give: "heart"
        case .history: "clock.arrow.circlepath"
        }
    }
}

enum Route: Hashable {
    case search, settings, symbols, fabrics, stains, bag, add
    case symbol(CareMark), fabric(Fabric), stain(Spot, CareInput)
    case wash(CareInput), treat(CareInput)
    case garment(UUID), edit(UUID), log(UUID), records(UUID)
}

@Observable
final class Navigation {
    var tab = SectionTab.home
    var path: [Route] = []
    func push(_ route: Route) { path.append(route) }
    func back() { if !path.isEmpty { path.removeLast() } }
    func select(_ tab: SectionTab) {
        self.tab = tab
        path = []
    }
}

struct ContentView: View {
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav

    var body: some View {
        @Bindable var nav = nav
        NavigationStack(path: $nav.path) {
            VStack(spacing: 0) {
                Group {
                    switch nav.tab {
                    case .home: HomeView()
                    case .wardrobe: WardrobeView()
                    case .give: DonationView()
                    case .history: HistoryView()
                    }
                }.frame(maxHeight: .infinity)
                bottomBar
            }
            .navigationDestination(for: Route.self) { route in
                destination(route)
                    .toolbar(.hidden, for: .navigationBar)
                    .statusBarHidden()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .foregroundStyle(Color.textInk)
        .buttonStyle(Press())
        .alert("Storage issue", isPresented: Binding(get: { store.issue != nil }, set: { if !$0 { store.issue = nil } })) {
            Button("OK") { store.issue = nil }
        } message: { Text(store.issue ?? "") }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            ForEach(SectionTab.allCases, id: \.self) { tab in
                let active = tab == nav.tab
                Button { nav.select(tab) } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .symbolVariant(active ? .fill : .none)
                            .font(.system(size: 22, weight: active ? .semibold : .regular))
                            .frame(height: 27)
                        Text(tab.rawValue).font(.system(size: 12, weight: active ? .semibold : .medium))
                    }.foregroundStyle(active ? Color.forest : Color.muted)
                        .padding(.vertical, 11)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityIdentifier("tab.\(tab)")
            }
        }
        .padding(.horizontal, 6)
        .background { Color.white.ignoresSafeArea(edges: .bottom) }
        .overlay(alignment: .top) { Divider() }
    }

    @ViewBuilder func destination(_ route: Route) -> some View {
        switch route {
        case .search: GlobalSearch()
        case .settings: SettingsView()
        case .symbols: SymbolsView()
        case .symbol(let mark): SymbolDetail(mark: mark)
        case .fabrics: FabricsView()
        case .fabric(let fabric): FabricDetail(fabric: fabric)
        case .stains: StainsView()
        case .treat(let input): StainsView(input: input)
        case .stain(let spot, let input): TreatmentView(spot: spot, input: input)
        case .wash(let input): PlannerView(input: input)
        case .bag: BagPicker()
        case .add: EditGarment(item: Garment(), adding: true)
        case .garment(let id): GarmentView(id: id)
        case .edit(let id):
            if let item = store.item(id) { EditGarment(item: item, adding: false) }
        case .log(let id):
            if let item = store.item(id) { LogView(item: item) }
        case .records(let id): HistoryView(itemID: id)
        }
    }
}

enum Guide: String, CaseIterable {
    case symbols = "Symbols", fabrics = "Fabrics", stains = "Stains"
    var image: String {
        switch self {
        case .symbols: "guideTags"
        case .fabrics: "guideFabric"
        case .stains: "guideStain"
        }
    }
    var route: Route {
        switch self {
        case .symbols: .symbols
        case .fabrics: .fabrics
        case .stains: .stains
        }
    }
}

struct HomeView: View {
    @Environment(Navigation.self) var nav
    @Environment(ClosetStore.self) var store
    @State private var showingPrivacy = false
    var body: some View {
        Page(spacing: 22) {
            HStack(spacing: 9) {
                Rosette().frame(width: 35, height: 35)
                Text("Textivra").font(.titleFace(32)).tracking(-1.15)
                Spacer(minLength: 0)
                RoundButton(icon: "magnifyingglass", label: "Search") { nav.push(.search) }
                RoundButton(icon: "gearshape", label: "Settings") { nav.push(.settings) }
            }.foregroundStyle(Color.forest)
            Button { nav.push(.wash(CareInput())) } label: {
                Color.clear.aspectRatio(1.79, contentMode: .fit)
                    .background { Image("washHero").resizable().scaledToFill().allowsHitTesting(false).accessibilityHidden(true) }
                    .overlay(alignment: .leading) {
                        GeometryReader { geo in
                            let unit = min(geo.size.width / 362, 1.28)
                            VStack(alignment: .leading, spacing: 0) {
                                Text("WASH PLANNER").font(.system(size: 10.5 * unit, weight: .bold)).tracking(1.55 * unit)
                                    .foregroundStyle(Color.forest)
                                Text("Find your\nwash cycle")
                                    .font(.titleFace(26 * unit)).tracking(-0.74 * unit)
                                    .multilineTextAlignment(.leading).lineSpacing(-1)
                                    .padding(.top, 10 * unit)
                                HStack(spacing: 12 * unit) {
                                    Text("Get started")
                                    Image(systemName: "arrow.right")
                                }.font(.system(size: 14 * unit, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.vertical, 12 * unit).padding(.horizontal, 17 * unit)
                                    .background(Color.forest, in: Capsule())
                                    .padding(.top, 20 * unit)
                            }
                            .frame(maxHeight: .infinity, alignment: .leading)
                            .padding(.leading, 20 * unit)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24)).contentShape(Rectangle())
            }.accessibilityIdentifier("planner")
            VStack(alignment: .leading, spacing: 13) {
                SectionTitle(title: "Care guides")
                LazyVGrid(columns: threeColumns, spacing: 12) {
                    ForEach(Guide.allCases, id: \.self) { guide in
                        Button { nav.push(guide.route) } label: {
                            VStack(spacing: 9) {
                                Color.clear.aspectRatio(0.98, contentMode: .fit)
                                    .background { Image(guide.image).resizable().scaledToFill().allowsHitTesting(false).accessibilityHidden(true) }
                                    .clipShape(RoundedRectangle(cornerRadius: 17)).contentShape(Rectangle())
                                Text(guide.rawValue).font(.subheadline.weight(.semibold))
                            }
                        }.accessibilityIdentifier(guide.rawValue)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "My wardrobe", link: "View all") { nav.select(.wardrobe) }
                if store.items.isEmpty {
                    ActionButton(title: "Add your first item", icon: "plus", secondary: true) { nav.push(.add) }
                } else {
                    LazyVGrid(columns: threeColumns, spacing: 12) {
                        ForEach(store.items.prefix(3)) { item in
                            Button { nav.push(.garment(item.id)) } label: {
                                VStack(spacing: 9) {
                                    GarmentImage(item: item, ratio: 1.0)
                                    Text(item.name).font(.subheadline.weight(.medium)).lineLimit(1)
                                }
                            }
                        }
                    }
                }
            }
            Button { nav.select(.give) } label: {
                HStack(spacing: 14) {
                    Image("donation").resizable().scaledToFill().frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 14)).contentShape(Rectangle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pass it on").font(.titleFace(21))
                        Text("Prepare clothes to donate").font(.subheadline).foregroundStyle(Color.muted)
                    }.multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: "arrow.up.right").padding(.trailing, 6)
                }.padding(10).card()
            }
            Button { showingPrivacy = true } label: {
                HStack {
                    Image(systemName: "hand.raised.fill")
                    Text("Privacy Policy").fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }
                .foregroundStyle(Color.forest)
                .padding(18)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.forest.opacity(0.35)))
            }
            .accessibilityIdentifier("privacyPolicy")
        }
        .fullScreenCover(isPresented: $showingPrivacy) {
            BrowserScreen(mode: .policy) { showingPrivacy = false }
        }
    }
}
