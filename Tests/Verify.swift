// Run from the project root on macOS
// swiftc Textivra/{Fabric,ClosetStore}.swift Tests/Verify.swift -o /tmp/TextivraVerify && /tmp/TextivraVerify
import Foundation

@main
struct Verify {
    @MainActor static func main() {
        let dir = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = ClosetStore(directory: dir)
        let legacy = CareEntry(name: "Example", asset: "", kind: .wash, note: "Hand wash · 20°C · No \u{73}\u{70}\u{69}\u{6E}")
        precondition(legacy.displayNote == "Hand wash · 20°C · No extraction")
        precondition(store.items.count == 6 && store.entries.isEmpty)
        let item = Garment(name: "Quick test", style: .jeans, fabric: .denim, label: .regular, limit: 20)
        precondition(store.save(item, photo: nil))
        precondition(store.addEntry(for: CareInput(item), kind: .repair, note: "Zipper"))
        store.toggleBag(item.id)
        store.check(0)
        store.check(1)
        store.donate()
        precondition(store.item(item.id) != nil)
        store.destination = "Drop-off"
        store.check(2)
        let restart = ClosetStore(directory: dir)
        precondition(restart.checked.count == 3 && restart.bag.first?.id == item.id)
        restart.donate()
        precondition(restart.bag.isEmpty && restart.items.count == 6)
        let donated = ClosetStore(directory: dir)
        precondition(donated.entries.count == 2 && donated.item(item.id) == nil)
        let entry = donated.entries.first(where: { $0.kind == .donation })!
        precondition(entry.note == "Drop-off")
        donated.removeEntry(entry)
        precondition(donated.item(item.id)?.inBag == false && donated.entries.count == 1)
        precondition(donated.remove(donated.items))
        precondition(ClosetStore(directory: dir).items.isEmpty)
        var cases = 0
        for fabric in Fabric.allCases {
            for label in WashLabel.allCases where label.canWash {
                for shade in Shade.allCases {
                    for soil in Soil.allCases {
                        for limit in [20,30,40,50,60,70,95] {
                            var input = CareInput(fabric: fabric)
                            input.limit = limit
                            input.label = label
                            input.shade = shade
                            let plan = WashPlan(input: input, soil: soil)
                            precondition(plan.temperature <= limit)
                            if fabric.delicate { precondition(plan.temperature <= 30) }
                            if label == .hand || fabric.handOnly {
                                precondition(plan.byHand && plan.extraction == "No extraction")
                            }
                            if shade == .dark { precondition(plan.temperature <= 30) }
                            cases += 1
                        }
                    }
                }
            }
        }
        print("Storage, deletion, history, donation, undo and \(cases) wash plans passed.")
    }
}
