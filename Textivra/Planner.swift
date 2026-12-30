import SwiftUI

struct LabelFields: View {
    @Binding var label: WashLabel
    @Binding var limit: Int
    @AppStorage("fahrenheit") private var fahrenheit = false
    var body: some View {
        SelectRow(label: "Wash instruction on tag", value: label.rawValue) {
            ForEach(WashLabel.allCases, id: \.self) { choice in
                Button(choice.rawValue) { label = choice }
            }
        }
        if label.machine {
            SelectRow(label: "Maximum on tag", value: degrees(limit, fahrenheit: fahrenheit)) {
                ForEach([20, 30, 40, 50, 60, 70, 95], id: \.self) { value in
                    Button(degrees(value, fahrenheit: fahrenheit)) { limit = value }
                }
            }
        }
    }
}

struct FabricPicker: View {
    @Binding var fabric: Fabric
    var body: some View {
        SelectRow(label: "Fabric", value: fabric.name, asset: fabric.rawValue) {
            ForEach(Fabric.allCases) { choice in
                Button(choice.name) { fabric = choice }
            }
        }
    }
}

struct Choice<Value: RawRepresentable & CaseIterable & Hashable>: View where Value.RawValue == String {
    var title: String
    @Binding var value: Value
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.subheadline.weight(.semibold))
            HStack(spacing: 5) {
                ForEach(Array(Value.allCases), id: \.self) { option in
                    Button { value = option } label: {
                        Text(option.rawValue).font(.subheadline.weight(.medium))
                            .minimumScaleFactor(0.8).frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(value == option ? .white : Color.textInk)
                            .background(value == option ? Color.forest : Color.clear, in: Capsule())
                    }.accessibilityAddTraits(value == option ? .isSelected : [])
                }
            }.padding(4).background(Color.sand, in: Capsule())
        }
    }
}

struct ItemSelector: View {
    @Binding var input: CareInput
    @Environment(ClosetStore.self) private var store
    var body: some View {
        VStack(spacing: 11) {
            if !store.items.isEmpty {
                SelectRow(label: "Wardrobe item", value: store.item(input.garmentID)?.name ?? "Select an item (optional)") {
                    Button("Use a fabric") { input = CareInput(fabric: input.fabric) }
                    ForEach(store.items) { item in
                        Button(item.name) { input = CareInput(item) }
                    }
                }
            }
            if input.garmentID == nil {
                FabricPicker(fabric: $input.fabric)
            } else if let item = store.item(input.garmentID) {
                HStack(spacing: 15) {
                    GarmentImage(item: item, ratio: 1).frame(width: 76)
                    VStack(alignment: .leading, spacing: 4) {
                        Caption(item.isExample ? "Example item" : "In your wardrobe")
                        Text(item.fabric.name).font(.titleFace(23))
                        Text(input.label.rawValue).font(.footnote).foregroundStyle(Color.muted)
                    }
                    Spacer()
                }
            }
        }
    }
}

struct CareMetrics: View {
    let labels: [(String, String, String)]
    var body: some View {
        VStack(spacing: 14) {
            ForEach(labels.indices, id: \.self) { i in
                let field = labels[i]
                if i > 0 { Divider() }
                HStack(spacing: 13) {
                    Image(systemName: field.0).foregroundStyle(Color.forest).font(.title3).frame(width: 25)
                    Text(field.1).font(.subheadline).foregroundStyle(Color.muted)
                    Spacer(minLength: 0)
                    Text(field.2).font(.subheadline.weight(.semibold)).multilineTextAlignment(.trailing)
                }
            }
        }.padding(18).card()
    }
}

struct PlannerView: View {
    @State var input: CareInput
    @State private var soil = Soil.normal
    @AppStorage("fahrenheit") private var fahrenheit = false
    @Environment(Navigation.self) var nav
    @Environment(ClosetStore.self) var store
    private var plan: WashPlan { WashPlan(input: input, soil: soil) }
    var body: some View {
        Page(spacing: 18) {
            Header("Wash planner")
            ItemSelector(input: $input)
            if input.garmentID == nil || store.item(input.garmentID)?.label == .unknown {
                VStack(spacing: 11) {
                    LabelFields(label: $input.label, limit: $input.limit)
                }
            }
            if input.label.canWash {
                if input.garmentID == nil { Choice(title: "Color", value: $input.shade) }
                Choice(title: "Soil level", value: $soil)
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(title: "Suggested care")
                    CareMetrics(labels: [
                        ("washer", "Cycle", plan.cycle),
                        ("thermometer.medium", "Water", degrees(plan.temperature, fahrenheit: fahrenheit)),
                        ("tornado", "Water extraction", plan.extraction),
                        ("drop", "Detergent", input.fabric.detergent),
                        ("wind", "Drying", input.fabric.dry)
                    ])
                }
                Text(plan.preparation).paragraph()
                Hint(text: plan.advice, icon: "leaf")
                Text("Follow all tag instructions, including any drying restrictions. Log a wash only after you’ve finished.").font(.footnote).foregroundStyle(Color.muted)
                ActionButton(title: "Log completed wash", icon: "checkmark") {
                    let note = "\(plan.cycle) · \(degrees(plan.temperature, fahrenheit: fahrenheit)) · \(plan.extraction == "No extraction" ? plan.extraction : plan.extraction + " extraction")"
                    if store.addEntry(for: input, kind: .wash, note: note) { nav.select(.history) }
                }
            } else {
                Hint(text: input.restriction)
                ActionButton(title: "Decode care symbols", icon: "arrow.right", secondary: true) { nav.push(.symbols) }
            }
        }
    }
}

struct FabricsView: View {
    @State private var query = ""
    @State private var filter = "All"
    @Environment(Navigation.self) var nav
    var body: some View {
        Page(spacing: 18) {
            Header("Fabric library")
            SearchBox(query: $query, hint: "Search fabrics")
            Filters(options: ["All"] + FiberGroup.allCases.map(\.rawValue), selected: $filter)
            let results = Fabric.allCases.filter { $0.name.matches(query) && (filter == "All" || $0.group.rawValue == filter) }
            if results.isEmpty { Placeholder(title: "No fabrics found") }
            LazyVGrid(columns: twoColumns, spacing: 18) {
                ForEach(results) { fabric in
                    Button { nav.push(.fabric(fabric)) } label: {
                        VStack(alignment: .leading, spacing: 7) {
                            Color.clear.aspectRatio(1.36, contentMode: .fit)
                                .background { Image(fabric.rawValue).resizable().scaledToFill().allowsHitTesting(false).accessibilityHidden(true) }
                                .clipShape(RoundedRectangle(cornerRadius: 18)).contentShape(Rectangle())
                            HStack {
                                Text(fabric.name).font(.titleFace(21))
                                Spacer()
                                Image(systemName: "arrow.up.right").font(.footnote).foregroundStyle(Color.muted)
                            }
                            Text(fabric.group.rawValue).font(.subheadline).foregroundStyle(Color.muted)
                        }
                    }.accessibilityIdentifier(fabric.name)
                }
            }
        }
    }
}

struct FabricDetail: View {
    let fabric: Fabric
    @Environment(Navigation.self) var nav
    var body: some View {
        Page(spacing: 18) {
            Header("Fabric guide")
            Color.clear.aspectRatio(1.95, contentMode: .fit)
                .background { Image(fabric.rawValue).resizable().scaledToFill().allowsHitTesting(false).accessibilityHidden(true) }
                .clipShape(RoundedRectangle(cornerRadius: 24)).contentShape(Rectangle())
                .allowsHitTesting(false)
            VStack(alignment: .leading, spacing: 9) {
                Caption(fabric.group.rawValue)
                Text(fabric.name).font(.titleFace(34)).accessibilityAddTraits(.isHeader)
                Text(fabric.description).paragraph()
            }
            CareMetrics(labels: [
                ("drop", "Detergent", fabric.detergent),
                ("wind", "Drying", fabric.dry)
            ])
            Hint(text: fabric.tip, icon: "leaf")
            Text("Check the tag first. These tips apply only to washable items.").font(.footnote).foregroundStyle(Color.muted)
            ActionButton(title: "Plan a wash", icon: "arrow.right") { nav.push(.wash(CareInput(fabric: fabric))) }
            ActionButton(title: "Treat a stain", icon: "drop", secondary: true) { nav.push(.treat(CareInput(fabric: fabric))) }
        }
    }
}
