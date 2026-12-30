import SwiftUI
import PhotosUI

struct GarmentImage: View {
    let item: Garment
    var ratio: CGFloat = 1.05
    var preview: Data?
    @Environment(ClosetStore.self) private var store

    var image: UIImage? {
        guard item.hasPhoto else { return nil }
        if let preview { return UIImage(data: preview) }
        return UIImage(contentsOfFile: store.photoLocation(item.id).path)
    }

    var body: some View {
        Color.sand.aspectRatio(ratio, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(item.style.rawValue).resizable().scaledToFit().padding(11)
                        .shadow(color: .black.opacity(0.10), radius: 3, y: 3)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 17)).contentShape(Rectangle())
            .accessibilityHidden(true)
    }
}

struct WardrobeView: View {
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    @State private var query = ""
    @State private var filter = "All"

    var body: some View {
        Page(spacing: 18) {
            Header("My wardrobe", back: false) {
                RoundButton(icon: "plus", label: "Add item", filled: true) { nav.push(.add) }
            }
            if store.items.isEmpty {
                Placeholder(title: "Make it yours", message: "Add a garment to keep its care label and history together.", icon: "hanger")
                ActionButton(title: "Add an item", icon: "plus") { nav.push(.add) }
            } else {
                SearchBox(query: $query, hint: "Search items or fabrics")
                Filters(options: ["All", "Natural", "Synthetic", "Regenerated", "To donate"], selected: $filter)
                let items = store.items.filter { item in
                    "\(item.name) \(item.fabric.name)".matches(query) &&
                        (filter == "All" || filter == item.fabric.group.rawValue || (filter == "To donate" && item.inBag))
                }
                if items.isEmpty { Placeholder(title: "No matching items") }
                LazyVGrid(columns: twoColumns, spacing: 20) {
                    ForEach(items) { item in
                        Button { nav.push(.garment(item.id)) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                GarmentImage(item: item, ratio: 0.94)
                                    .overlay(alignment: .topTrailing) {
                                        if item.inBag {
                                            Image(systemName: "heart.fill").foregroundStyle(Color.forest).padding(10)
                                                .background(.white, in: Circle()).padding(8)
                                                .accessibilityLabel("Ready to give")
                                        }
                                    }
                                Text(item.name).font(.headline).lineLimit(1)
                                Text(item.fabric.name).font(.subheadline).foregroundStyle(Color.muted)
                            }
                        }.accessibilityIdentifier(item.name)
                    }
                }
                if store.items.contains(where: \.isExample) {
                    Hint(text: "Your starter wardrobe includes examples. Edit them to match your own tags or remove them in Settings.")
                }
            }
        }
    }
}

struct EditGarment: View {
    @State var item: Garment
    var adding: Bool
    @State private var pickerItem: PhotosPickerItem?
    @State private var photo: Data?
    @State private var loading = false
    @State private var failed = false
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    @FocusState private var typing: Bool
    var body: some View {
        Page(spacing: 18) {
            Header(adding ? "Add item" : "Edit item")
            HStack(spacing: 18) {
                GarmentImage(item: item, ratio: 1, preview: photo).frame(width: 110)
                VStack(alignment: .leading, spacing: 12) {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(item.hasPhoto ? "Change photo" : "Choose photo", systemImage: "photo")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.forest)
                    }.disabled(loading)
                    if loading { ProgressView() }
                    else if item.hasPhoto {
                        Button("Remove photo") { clearPhoto() }.foregroundStyle(Color.muted).font(.subheadline)
                    } else { Text("Or choose an illustration below.").font(.footnote).foregroundStyle(Color.muted) }
                }
            }
            if failed { Text("Couldn’t load the photo. Try a different one.").font(.footnote).foregroundStyle(.red) }
            ScrollView(.horizontal) {
                HStack(spacing: 9) {
                    ForEach(Style.allCases, id: \.self) { style in
                        Button {
                            clearPhoto()
                            item.style = style
                        } label: {
                            Image(style.rawValue).resizable().scaledToFit().frame(width: 49,height: 52)
                                .padding(9).background(Color.sand, in: RoundedRectangle(cornerRadius: 12))
                                .overlay {
                                    if !item.hasPhoto && item.style == style {
                                        RoundedRectangle(cornerRadius: 12).strokeBorder(Color.forest, lineWidth: 2)
                                    }
                                }
                        }.accessibilityLabel(style.name)
                    }
                }
            }.scrollIndicators(.hidden).disabled(loading)
            TextField("Item name", text: $item.name)
                .textInputAutocapitalization(.words).focused($typing).submitLabel(.done)
                .padding().card()
            FabricPicker(fabric: $item.fabric)
            Choice(title: "Color", value: $item.shade)
            LabelFields(label: $item.label, limit: $item.limit)
            TextField("Care notes (optional)", text: $item.notes, axis: .vertical)
                .lineLimit(2...6).focused($typing).padding().card()
            ActionButton(title: "Save item", icon: "checkmark") {
                item.name = item.name.trimmed
                item.notes = item.notes.trimmed
                item.isExample = false
                if store.save(item, photo: photo) { nav.back() }
            }.disabled(item.name.trimmed.isEmpty || loading)
        }
        .task(id: pickerItem) {
            guard let pickerItem else { return }
            loading = true
            failed = false
            defer { loading = false }
            guard let data = try? await pickerItem.loadTransferable(type: Data.self),
                  let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 1024
                  ] as CFDictionary),
                  let output = UIImage(cgImage: thumb).jpegData(compressionQuality: 0.84) else {
                failed = true
                return
            }
            photo = output
            item.hasPhoto = true
        }
    }

    private func clearPhoto() {
        item.hasPhoto = false
        photo = nil
        pickerItem = nil
        failed = false
    }
}

struct GarmentView: View {
    let id: UUID
    @Environment(ClosetStore.self) private var store
    @Environment(Navigation.self) private var nav
    @AppStorage("fahrenheit") private var fahrenheit = false
    @State private var confirm = false
    var body: some View {
        Page(spacing: 18) {
            if let item = store.item(id) {
                Header("Item details") {
                    RoundButton(icon: "pencil", label: "Edit item") { nav.push(.edit(item.id)) }
                }
                GarmentImage(item: item, ratio: 1.58)
                VStack(alignment: .leading, spacing: 8) {
                    Caption("\(item.fabric.name)  ·  \(item.shade.rawValue)")
                    Text(item.name).font(.titleFace(31))
                    if !item.notes.isEmpty { Text(item.notes).paragraph() }
                }
                let maximum = item.label.machine ? " · \(degrees(item.limit, fahrenheit: fahrenheit))" : ""
                CareMetrics(labels: [
                    ("tag", "Care tag", item.label.rawValue + maximum),
                    ("clock", "Last care", store.entries.first { $0.itemID == id }.map { shortDate($0.date) } ?? "No entries")
                ])
                if item.isExample { Hint(text: "Example item. Edit the details to match your own garment before washing.") }
                ActionButton(title: "Plan a wash", icon: "arrow.right") { nav.push(.wash(CareInput(item))) }
                VStack(spacing: 0) {
                    MenuLink(label: "Treat a stain", icon: "drop") { nav.push(.treat(CareInput(item))) }
                    Divider()
                    MenuLink(label: "Log care", icon: "plus.circle") { nav.push(.log(id)) }
                    Divider()
                    MenuLink(label: "Care history", icon: "clock.arrow.circlepath") { nav.push(.records(id)) }
                    Divider()
                    MenuLink(label: "About \(item.fabric.name.lowercased())", icon: "book") { nav.push(.fabric(item.fabric)) }
                    Divider()
                    MenuLink(label: item.inBag ? "Remove from donation bag" : "Add to donation bag", icon: "heart") {
                        store.toggleBag(item.id)
                    }
                }.padding(.horizontal, 15).card()
                Button("Delete item", role: .destructive) { confirm = true }
                    .foregroundStyle(.red).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
        }
        .alert("Delete item?", isPresented: $confirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let item = store.item(id), store.remove([item]) { nav.back() }
            }
        } message: { Text("The item and its photo will be removed. Past care entries will stay in History.") }
    }
}

struct MenuLink: View {
    let label: String
    let icon: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon).foregroundStyle(Color.forest).frame(width: 24)
                Text(label).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Color.muted)
            }.padding(.vertical, 17).contentShape(Rectangle())
        }
    }
}
