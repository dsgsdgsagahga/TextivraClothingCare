import SwiftUI

struct BagPicker: View {
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    var body: some View {
        Page(spacing: 17) {
            Header("Donation bag")
            Text("Select the clothes you plan to pass on. You can change your selection at any time.").paragraph()
            if store.items.isEmpty {
                ActionButton(title: "Add a wardrobe item", icon: "plus") { nav.push(.add) }
            }
            ForEach(store.items) { item in
                Button { store.toggleBag(item.id) } label: {
                    HStack(spacing: 14) {
                        GarmentImage(item: item, ratio: 1).frame(width: 64)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.name).font(.headline)
                            Text(item.fabric.name).font(.subheadline).foregroundStyle(Color.muted)
                        }
                        Spacer()
                        Image(systemName: item.inBag ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(item.inBag ? Color.forest : Color.muted)
                    }.padding(10).card()
                }.accessibilityValue(item.inBag ? "Selected" : "Not selected")
            }
        }
        .safeAreaInset(edge: .bottom) {
            ActionButton(title: "Done (\(store.bag.count))", icon: "checkmark") { nav.back() }
                .padding(.horizontal, 20).padding(.vertical, 8).background(Color.paper)
        }
    }
}

struct DonationView: View {
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    @State private var confirm = false
    private let checks = [
        "Everything is clean and completely dry.",
        "I checked seams, fasteners and pockets, and made any needed repairs.",
        "The recipient accepts these items in their current condition."
    ]

    var body: some View {
        @Bindable var store = store
        Page(spacing: 20) {
            Header("Give back", back: false)
            Color.clear.aspectRatio(2.05, contentMode: .fit)
                .background { Image("donation").resizable().scaledToFill().allowsHitTesting(false).accessibilityHidden(true) }
                .clipShape(RoundedRectangle(cornerRadius: 22)).contentShape(Rectangle())
            if store.bag.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(title: "Give clothes a second life")
                    Text("Choose wearable pieces from your wardrobe, check what a local charity needs and prepare a bag for drop-off.").paragraph()
                }
                ActionButton(title: "Choose items", icon: "plus") { nav.push(.bag) }
                VStack(alignment: .leading, spacing: 9) {
                    SectionTitle(title: "Before you donate")
                    ForEach(checks.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: 13) {
                            Image(systemName: ["washer", "scissors", "heart"][i])
                                .foregroundStyle(Color.forest).frame(width: 22).padding(10).background(Color.mist, in: Circle())
                            Text(["Wash and dry each item according to its tag.", "Repair loose buttons or hems and empty every pocket.", "Ask which sizes, seasons and types of clothing the charity accepts."][i])
                                .font(.subheadline).lineSpacing(3).frame(minHeight: 42, alignment: .leading)
                        }.padding(.vertical, 4)
                    }
                }
            } else {
                VStack(spacing: 10) {
                    SectionTitle(title: "Donation bag (\(store.bag.count))", link: "Edit") { nav.push(.bag) }
                    ForEach(store.bag) { item in
                        Button { nav.push(.garment(item.id)) } label: {
                            HStack(spacing: 14) {
                                GarmentImage(item: item, ratio: 1).frame(width: 58)
                                Text(item.name).font(.headline)
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote)
                            }.padding(10).card()
                        }
                    }
                }
                TextField("Recipient or drop-off location (optional)", text: $store.destination)
                    .padding().card()
                VStack(alignment: .leading, spacing: 6) {
                    SectionTitle(title: "Ready to give?")
                    ForEach(checks.indices, id: \.self) { i in
                        CheckRow(text: checks[i], done: store.checked.contains(i)) { store.check(i) }
                    }
                }
                ActionButton(title: "Mark as donated", icon: "heart") { confirm = true }
                    .disabled(store.checked.count != checks.count)
            }
            Link(destination: URL(string: "https://maps.apple.com/?q=clothing%20donation%20center")!) {
                Label("Find drop-off locations in Maps", systemImage: "map").font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.forest).frame(maxWidth: .infinity).padding(.top, 22).padding(.bottom, 8)
            }
            Hint(text: "If something is too worn to pass on, check whether a local textile recycler accepts it. Call ahead before dropping anything off.", icon: "leaf")
        }
        .alert("Have you handed over the clothes?", isPresented: $confirm) {
            Button("Not yet", role: .cancel) {}
            Button("Mark donated") {
                store.donate()
                if store.bag.isEmpty { nav.select(.history) }
            }
        } message: { Text("They’ll move from your wardrobe to History. You can restore an item by removing its donation record.") }
    }
}

func shortDate(_ date: Date) -> String {
    date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: Locale(identifier: "en_US")))
}

struct LogView: View {
    let item: Garment
    @State private var kind = CareKind.wash
    @State private var date = Date()
    @State private var note = ""
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    var body: some View {
        Page {
            Header("Log care")
            HStack(spacing: 16) {
                GarmentImage(item: item, ratio: 1).frame(width: 84)
                Text(item.name).font(.titleFace(24))
            }
            SelectRow(label: "Activity", value: kind.rawValue) {
                ForEach(CareKind.allCases.filter { $0 != .donation }, id: \.self) { action in
                    Button(action.rawValue) { kind = action }
                }
            }
            DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date).padding(12).card()
            TextField("Details (optional)", text: $note, axis: .vertical)
                .lineLimit(3...6).padding().card()
            ActionButton(title: "Save entry", icon: "checkmark") {
                if store.addEntry(for: CareInput(item), kind: kind, note: note.trimmed, date: date) { nav.select(.history) }
            }
        }
    }
}

struct HistoryView: View {
    var itemID: UUID?
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    @State private var selected = "All"
    @State private var removal: CareEntry?
    private var entries: [CareEntry] {
        store.entries.filter { (itemID == nil || $0.itemID == itemID) && (selected == "All" || $0.kind.rawValue == selected) }
    }
    var body: some View {
        Page(spacing: 18) {
            Header("Care history", back: itemID != nil) {
                if let itemID {
                    RoundButton(icon: "plus", label: "Log care", filled: true) { nav.push(.log(itemID)) }
                }
            }
            if let item = store.item(itemID) { Text(item.name).font(.headline) }
            Filters(options: ["All"] + CareKind.allCases.map(\.rawValue), selected: $selected)
            if entries.isEmpty {
                Placeholder(title: "No entries yet", message: "Log a wash, a repair or another care activity to see it here.", icon: "clock.arrow.circlepath")
                if itemID == nil {
                    ActionButton(title: "Open wardrobe", icon: "hanger", secondary: true) { nav.select(.wardrobe) }
                }
            } else {
                let groups = Dictionary(grouping: entries) { Calendar.current.startOfDay(for: $0.date) }
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(groups.keys.sorted(by: >), id: \.self) { day in
                        Caption(Calendar.current.isDateInToday(day) ? "Today" : shortDate(day)).padding(.top, 8)
                        ForEach(groups[day] ?? []) { entry in
                            HStack(alignment: .top, spacing: 12) {
                                if let item = store.item(entry.itemID, includeDonated: true) {
                                    GarmentImage(item: item, ratio: 1).frame(width: 64)
                                } else {
                                    Image(entry.asset).resizable().scaledToFit().frame(width: 56,height: 56)
                                        .padding(4).background(Color.sand).clipShape(RoundedRectangle(cornerRadius: 14)).contentShape(Rectangle())
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(entry.name).font(.headline)
                                    Label(entry.kind.rawValue, systemImage: entry.kind.icon).font(.subheadline).foregroundStyle(Color.forest)
                                    if !entry.note.isEmpty { Text(entry.displayNote).font(.footnote).foregroundStyle(Color.muted) }
                                }
                                Spacer(minLength: 0)
                                Menu {
                                    if let id = store.item(entry.itemID)?.id {
                                        Button("View item") { nav.push(.garment(id)) }
                                    }
                                    Button(entry.kind == .donation ? "Undo donation" : "Delete entry", role: .destructive) { removal = entry }
                                } label: {
                                    Image(systemName: "ellipsis").frame(width: 34,height: 32).contentShape(Rectangle())
                                }.accessibilityLabel("Entry options")
                            }.padding(13).card()
                        }
                    }
                }
            }
        }
        .alert(removal?.kind == .donation ? "Restore item to wardrobe?" : "Delete entry?",
               isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
               presenting: removal) { entry in
            Button("Cancel", role: .cancel) {}
            Button(entry.kind == .donation ? "Restore" : "Delete", role: .destructive) { store.removeEntry(entry) }
        } message: { _ in Text("This care record will be removed from History.") }
    }
}
