import SwiftUI

struct GlobalSearch: View {
    @State private var query = ""
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    var body: some View {
        Page(spacing: 16) {
            Header("Search")
            SearchBox(query: $query, hint: "Items, fabrics, stains or symbols")
            if query.trimmed.isEmpty {
                SectionTitle(title: "Browse")
                VStack(spacing: 0) {
                    MenuLink(label: "Wash planner", icon: "washer") { nav.push(.wash(CareInput())) }
                    Divider()
                    MenuLink(label: "Care symbols", icon: "tag") { nav.push(.symbols) }
                    Divider()
                    MenuLink(label: "Fabric library", icon: "book") { nav.push(.fabrics) }
                    Divider()
                    MenuLink(label: "Stain removal", icon: "drop") { nav.push(.stains) }
                }.padding(.horizontal, 15).card()
            } else {
                let items = store.items.filter { "\($0.name) \($0.fabric.name)".matches(query) }
                let marks = CareMark.all.filter { $0.matches(query) }
                let spots = Spot.allCases.filter { $0.name.matches(query) }
                let fabrics = Fabric.allCases.filter { "\($0.name) \($0.group.rawValue)".matches(query) }
                if items.isEmpty && marks.isEmpty && spots.isEmpty && fabrics.isEmpty {
                    Placeholder(title: "No matches")
                }
                if !items.isEmpty {
                    SectionTitle(title: "My wardrobe")
                    ForEach(items) { item in
                        MenuLink(label: item.name, icon: "hanger") { nav.push(.garment(item.id)) }
                    }
                }
                if !fabrics.isEmpty {
                    SectionTitle(title: "Fabrics")
                    ForEach(fabrics) { fabric in
                        MenuLink(label: fabric.name, icon: "book") { nav.push(.fabric(fabric)) }
                    }
                }
                if !spots.isEmpty {
                    SectionTitle(title: "Stains")
                    ForEach(spots) { spot in
                        MenuLink(label: spot.name, icon: "drop") { nav.push(.stain(spot, CareInput())) }
                    }
                }
                if !marks.isEmpty {
                    SectionTitle(title: "Symbols")
                    ForEach(marks) { mark in MarkRow(mark: mark) }
                }
            }
        }
    }
}

struct SettingsView: View {
    @AppStorage("fahrenheit") private var fahrenheit = false
    @Environment(ClosetStore.self) var store
    @State private var confirm = false
    private let sources = [
        ("Care symbols · GINETEX", "https://www.ginetex.net/article/FR/care-symbols"),
        ("Stains · American Cleaning Institute", "https://www.cleaninginstitute.org/cleaning-tips/clothes/stain-removal-guide"),
        ("Wool care · Woolmark", "https://www.woolmark.com/care/how-to-wash-wool/")
    ]
    var body: some View {
        Page {
            Header("Settings")
            Toggle("Use Fahrenheit", isOn: $fahrenheit).padding(16).card()
            if store.items.contains(where: \.isExample) {
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(title: "Starter wardrobe")
                    Text("Keep the examples you find useful by editing their details. Removing examples keeps your own items and care entries.").paragraph()
                    ActionButton(title: "Remove example items", secondary: true) { confirm = true }
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "Privacy")
                Text("Your photos, wardrobe and history are saved locally. Textivra has no account or tracking. External links open in other apps.").paragraph()
            }
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "Care references")
                Text("Use the garment label and product instructions first. The guides cover common cases. Ask a professional when in doubt.").paragraph()
                ForEach(sources, id: \.1) { source in
                    Link(destination: URL(string: source.1)!) {
                        HStack {
                            Text(source.0)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                        }.font(.subheadline.weight(.medium)).padding(14).card()
                    }
                }
            }
        }
        .alert("Remove all example items?", isPresented: $confirm) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { store.remove(store.items.filter(\.isExample)) }
        } message: { Text("This cannot be undone.") }
    }
}
