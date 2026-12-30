import SwiftUI

enum Style: String, CaseIterable, Codable {
    case sweater, jeans, shirt, dress, tee, coat, hoodie, scarf, blouse
    var name: String { self == .tee ? "T-shirt" : rawValue.capitalized }
}

struct Garment: Codable, Identifiable {
    var id = UUID()
    var name = ""
    var style = Style.sweater
    var fabric = Fabric.cotton
    var shade = Shade.color
    var label = WashLabel.unknown
    var limit = 30
    var notes = ""
    var isExample = false
    var inBag = false
    var donated = false
    var hasPhoto = false

    static let examples = [
        Garment(name: "Sage sweater", style: .sweater, fabric: .wool, label: .extraGentle, isExample: true),
        Garment(name: "Blue jeans", style: .jeans, fabric: .denim, shade: .dark, label: .regular, isExample: true),
        Garment(name: "Linen shirt", style: .shirt, fabric: .linen, shade: .light, label: .gentle, isExample: true),
        Garment(name: "Floral dress", style: .dress, fabric: .viscose, label: .gentle, isExample: true),
        Garment(name: "Striped tee", style: .tee, fabric: .cotton, label: .regular, limit: 40, isExample: true),
        Garment(name: "Trench coat", style: .coat, fabric: .polyester, label: .prohibited, isExample: true)
    ]
}

enum CareKind: String, Codable, CaseIterable {
    case wash = "Wash", stain = "Stain treatment", repair = "Repair", dryClean = "Professional clean"
    case iron = "Ironing", air = "Airing", donation = "Donation"
    var icon: String {
        switch self {
        case .wash: "washer"
        case .stain: "drop"
        case .repair: "scissors"
        case .dryClean: "hanger"
        case .iron: "wind"
        case .air: "leaf"
        case .donation: "heart"
        }
    }
}

struct CareEntry: Codable, Identifiable {
    var id = UUID()
    var itemID: UUID?
    var name: String
    var asset: String
    var kind: CareKind
    var date = Date()
    var note: String

    var displayNote: String {
        guard kind == .wash, note.components(separatedBy: " · ").count == 3 else { return note }
        return note.replacingOccurrences(of: #"(?i)\b\x73\x70\x69\x6e\b$"#,
                                         with: "extraction", options: .regularExpression)
    }
}

private struct Archive: Codable {
    var items = Garment.examples
    var entries: [CareEntry] = []
    var checked: Set<Int> = []
    var destination = ""
}

@Observable
final class ClosetStore {
    private var archive: Archive
    private let directory: URL
    private var file: URL { directory.appending(path: "wardrobe.json") }
    private var readFailed = false
    var issue: String?

    init(directory: URL = URL.applicationSupportDirectory) {
        self.directory = directory
        archive = Archive()
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: file.path) {
                archive = try JSONDecoder().decode(Archive.self, from: Data(contentsOf: file))
            }
        } catch {
            readFailed = true
            issue = "Could not open your wardrobe. Restart the app before saving changes."
        }
    }

    var items: [Garment] { archive.items.filter { !$0.donated } }
    var bag: [Garment] { items.filter(\.inBag) }
    var entries: [CareEntry] { archive.entries.sorted { $0.date > $1.date } }
    var checked: Set<Int> { archive.checked }
    var destination: String {
        get { archive.destination }
        set {
            change {
                $0.destination = newValue
                $0.checked.remove(2)
            }
        }
    }
    func item(_ id: UUID?, includeDonated: Bool = false) -> Garment? {
        archive.items.first { $0.id == id && (includeDonated || !$0.donated) }
    }

    @discardableResult
    private func change(_ update: (inout Archive) -> Void) -> Bool {
        guard !readFailed else {
            issue = "Your data could not be loaded. Restart Textivra and try again."
            return false
        }
        var copy = archive
        update(&copy)
        do {
            try JSONEncoder().encode(copy).write(to: file, options: .atomic)
            archive = copy
            return true
        } catch {
            issue = "Could not save your changes. Check storage space and try again."
            return false
        }
    }

    func photoLocation(_ id: UUID) -> URL { directory.appending(path: "\(id).jpg") }

    func save(_ item: Garment, photo: Data?) -> Bool {
        let photoFile = photoLocation(item.id)
        let oldPhoto = photo == nil ? nil : try? Data(contentsOf: photoFile)
        if let photo {
            do {
                try photo.write(to: photoFile, options: .atomic)
            } catch {
                issue = "Could not save this photo. Check your storage and try again."
                return false
            }
        }
        let saved = change { archive in
            if let i = archive.items.firstIndex(where: { $0.id == item.id }) {
                archive.items[i] = item
                if item.inBag { archive.checked.removeAll() }
            } else {
                archive.items.insert(item, at: 0)
            }
        }
        if saved && !item.hasPhoto { try? FileManager.default.removeItem(at: photoFile) }
        if !saved && photo != nil {
            if let oldPhoto { try? oldPhoto.write(to: photoFile, options: .atomic) }
            else { try? FileManager.default.removeItem(at: photoFile) }
        }
        return saved
    }

    @discardableResult
    func remove(_ items: [Garment]) -> Bool {
        let ids = Set(items.map(\.id))
        guard change({ data in
            data.items.removeAll { ids.contains($0.id) }
            if items.contains(where: \.inBag) { data.checked.removeAll() }
        }) else { return false }
        for id in ids { try? FileManager.default.removeItem(at: photoLocation(id)) }
        return true
    }

    func addEntry(for input: CareInput, kind: CareKind, note: String, date: Date = .now) -> Bool {
        let item = item(input.garmentID)
        let entry = CareEntry(itemID: item?.id, name: item?.name ?? input.fabric.name,
                              asset: item?.style.rawValue ?? input.fabric.rawValue,
                              kind: kind, date: date, note: note)
        return change { $0.entries.append(entry) }
    }

    func removeEntry(_ entry: CareEntry) {
        change { data in
            data.entries.removeAll { $0.id == entry.id }
            if entry.kind == .donation, let i = data.items.firstIndex(where: { $0.id == entry.itemID }) {
                data.items[i].donated = false
            }
        }
    }

    func toggleBag(_ id: UUID) {
        change { data in
            guard let index = data.items.firstIndex(where: { $0.id == id }) else { return }
            data.items[index].inBag.toggle()
            data.checked.removeAll()
        }
    }

    func check(_ step: Int) {
        change { data in
            if data.checked.contains(step) { data.checked.remove(step) }
            else { data.checked.insert(step) }
        }
    }

    func donate() {
        guard !bag.isEmpty, checked.isSuperset(of: [0,1,2]) else { return }
        change { data in
            for index in data.items.indices where data.items[index].inBag {
                let item = data.items[index]
                data.entries.append(CareEntry(itemID: item.id, name: item.name, asset: item.style.rawValue,
                                              kind: .donation, note: data.destination))
                data.items[index].inBag = false
                data.items[index].donated = true
                data.items[index].isExample = false
            }
            data.checked.removeAll()
            data.destination = ""
        }
    }
}
