import SwiftUI

enum StainAge: String, CaseIterable {
    case fresh = "Fresh", dried = "Dried"
}

enum Spot: String, CaseIterable, Identifiable {
    case coffee, wine, oil, chocolate, berries, grass, mud, lipstick, ink
    var id: String { rawValue }
    var name: String {
        switch self {
        case .wine: "Red wine"
        case .oil: "Cooking oil"
        default: rawValue.capitalized
        }
    }

    var first: String {
        switch self {
        case .coffee, .wine: "Blot up the \(name.lowercased()) with a clean white cloth. Work from the edge toward the center."
        case .oil: "Lift food residue and blot excess cooking oil with plain absorbent paper."
        case .chocolate: "Lift excess chocolate with a spoon, keeping the clean side of the fabric away from the mark."
        case .berries: "Pick off fruit pieces and gently blot the juice with a clean white cloth."
        case .grass: "Lift any blades of grass and shake away loose dirt without rubbing the green mark."
        case .mud: "Let the mud dry completely. Lift the crust gently with a spoon."
        case .lipstick: "Use the edge of a spoon to lift the waxy residue. Press a white towel against the mark."
        case .ink: "Place white towels on either side of the ink. Blot gently, changing the towels as they pick up color."
        }
    }

    var treatment: String {
        switch self {
        case .coffee, .wine: "Flush the back of the mark with cool water before applying a little liquid laundry detergent."
        case .oil: "Use a prewash product labeled for cooking grease on this fabric. Follow its application and rinse directions."
        case .chocolate: "Run cold water through the back of the spot. Dab a little liquid detergent onto the remaining cocoa and fat."
        case .berries: "Rinse from the back with cool water to push out the juice. Apply a fabric-safe prewash treatment."
        case .grass: "Use a prewash product labeled for grass stains and this fabric. Follow its treatment time."
        case .mud: "Rinse out remaining soil from the reverse side with cold water, then apply liquid laundry detergent."
        case .lipstick: "Apply a prewash product labeled for oily makeup. Blot onto a clean white towel and follow its rinse directions."
        case .ink: "Identify the ink. Only flush with cool water if you know it is washable ink. Bring permanent or unknown ink to a professional."
        }
    }

    func steps(for input: CareInput, age: StainAge) -> [String] {
        let start = age == .fresh ? first : "Gently lift any dried residue with a smooth spoon. Avoid scraping the fibers or rubbing the mark."
        let consult = "Tell a professional cleaner about the \(name.lowercased()) mark, how long it has been there and any products used."
        if input.fabric == .silk || input.fabric == .cashmere || (input.fabric.delicate && [.oil, .ink, .lipstick].contains(self)) {
            return [start, "Keep the area dry. Spot cleaning \(input.fabric.name.lowercased()) can leave a ring or disturb the finish.", consult]
        }
        let test = "Test \(input.fabric.detergent.lowercased()) or your chosen product on a hidden seam. Stop if color transfers or the texture changes."
        if input.fabric.delicate {
            return [start, test,
                    "If the tag permits, gently blot with diluted \(input.fabric.detergent.lowercased()). Use cool water and avoid soaking or scrubbing.",
                    "Rinse as the label allows and lay flat to dry. If the mark persists, ask a professional cleaner."]
        }
        if self == .ink { return [start, treatment, "For washable ink only, wash according to the care tag. Air dry and inspect the mark."] }
        let end = self == .oil
            ? "Wash as the label directs. Keep out of the tumble dryer and away from heat. If oil remains, seek professional advice."
            : "Wash as the care tag directs. Air dry and inspect before using heat. Ask a cleaner about persistent marks."
        let extra = age == .dried ? " For a set mark, follow the product’s instructions for old stains." : ""
        return [start, test, treatment + extra, end]
    }
}

struct StainsView: View {
    var input = CareInput()
    @State private var query = ""
    @Environment(Navigation.self) var nav
    var body: some View {
        Page(spacing: 18) {
            Header("Stain removal")
            SearchBox(query: $query, hint: "Search stains")
            let spots = Spot.allCases.filter { $0.name.matches(query) }
            if spots.isEmpty { Placeholder(title: "No stains found") }
            else {
                SectionTitle(title: "What left the mark?")
                LazyVGrid(columns: threeColumns, spacing: 22) {
                    ForEach(spots) { spot in
                        Button { nav.push(.stain(spot, input)) } label: {
                            VStack(spacing: 9) {
                                Image(spot.rawValue).resizable().aspectRatio(1, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 19))
                                Text(spot.name).font(.subheadline.weight(.medium)).minimumScaleFactor(0.85)
                            }
                        }
                    }
                }
            }
            Hint(text: "Check the care tag before treating a mark. Always test a hidden seam first and never mix cleaning products.", icon: "drop")
        }
    }
}

struct TreatmentView: View {
    let spot: Spot
    @State var input: CareInput
    @State private var age = StainAge.fresh
    @State private var completed: Set<Int> = []
    @Environment(ClosetStore.self) var store
    @Environment(Navigation.self) var nav
    var body: some View {
        Page(spacing: 18) {
            Header("Stain guide")
            HStack(spacing: 16) {
                Image(spot.rawValue).resizable().frame(width: 84,height: 84).clipShape(RoundedRectangle(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 5) {
                    Caption("Stain type")
                    Text(spot.name).font(.titleFace(29))
                }
            }
            ItemSelector(input: $input)
            if input.garmentID == nil || store.item(input.garmentID)?.label == .unknown {
                SelectRow(label: "Wash instruction on tag", value: input.label.rawValue) {
                    ForEach(WashLabel.allCases, id: \.self) { label in
                        Button(label.rawValue) { input.label = label }
                    }
                }
            }
            if input.label.canWash {
                Choice(title: "Stain age", value: $age)
                let steps = spot.steps(for: input, age: age)
                VStack(alignment: .leading, spacing: 9) {
                    SectionTitle(title: "Treatment steps")
                    ForEach(steps.indices, id: \.self) { i in
                        CheckRow(text: steps[i], done: completed.contains(i), index: i+1) {
                            if !completed.insert(i).inserted { completed.remove(i) }
                        }
                        if i < steps.count - 1 { Divider() }
                    }
                }
                Hint(text: "Never mix cleaning products. Follow the product instructions and any limits on the garment’s tag.")
                ActionButton(title: "Log treatment", icon: "checkmark") {
                    if store.addEntry(for: input, kind: .stain, note: "\(age.rawValue) \(spot.name.lowercased()) stain · \(input.fabric.name)") {
                        nav.select(.history)
                    }
                }.disabled(completed.count != steps.count)
            } else {
                Hint(text: input.restriction)
                ActionButton(title: "Decode care symbols", icon: "arrow.right", secondary: true) { nav.push(.symbols) }
            }
        }
        .onChange(of: input) { completed.removeAll() }
        .onChange(of: age) { completed.removeAll() }
    }
}
