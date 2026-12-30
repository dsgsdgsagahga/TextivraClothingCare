import Foundation

enum FiberGroup: String, CaseIterable {
    case natural = "Natural", synthetic = "Synthetic", regenerated = "Regenerated"
}

enum Fabric: String, CaseIterable, Codable, Identifiable {
    case cotton, linen, wool, silk, denim, polyester, viscose, nylon, cashmere
    var id: String { rawValue }
    var name: String { rawValue.capitalized }
    var group: FiberGroup {
        switch self {
        case .nylon, .polyester: .synthetic
        case .viscose: .regenerated
        default: .natural
        }
    }

    var description: String {
        switch self {
        case .cotton: "Cotton is a plant fiber that absorbs moisture and lets air through. It softens with wear, but heat can shrink a loose knit."
        case .linen: "Flax stems give linen its crisp texture and strength. It dries quickly and softens over time. Natural creases are part of its character."
        case .wool: "Crimped sheep fibers hold pockets of air. This makes wool warm for its weight. Moisture and friction can lock the scales together and cause felting."
        case .silk: "Long protein filaments from silkworm cocoons give silk its sheen. Certain dyes can bleed and even water can leave a ring."
        case .denim: "Denim is a twill weave, usually made from cotton. Its colored surface can rub off, especially when new. Check the fiber label for stretch blends."
        case .polyester: "This synthetic fiber holds its shape and dries quickly. Oily marks tend to cling to its surface and high heat can set creases."
        case .viscose: "Viscose is made from regenerated cellulose. It drapes like silk and absorbs moisture readily. A wet garment can stretch under its own weight."
        case .nylon: "A lightweight synthetic polyamide, nylon resists abrasion and dries quickly. Heat can distort it and rough fasteners can snag fine yarns."
        case .cashmere: "The fine undercoat of cashmere goats makes a soft, insulating yarn. Friction can form pills and rough handling can distort the knit."
        }
    }

    var tip: String {
        switch self {
        case .cotton: "Reshape seams while damp. Leave space between items so air can circulate."
        case .linen: "Smooth out folds while damp. If the label allows ironing, press on the reverse while slightly moist."
        case .wool: "Air between wears. Fold knits on a shelf to protect the shoulders from hanger marks."
        case .silk: "Keep away from direct sun. Check whether professional cleaning is required before using any water."
        case .denim: "Fasten the zip and turn inside out. Wash new dark denim separately to prevent dye transfer."
        case .polyester: "Skip softener on moisture-wicking sportswear and avoid high dryer heat."
        case .viscose: "Support the whole garment when lifting it from water. Roll in a clean towel without twisting."
        case .nylon: "Fasten hooks and zips first. Use a mesh bag for hosiery and thin pieces."
        case .cashmere: "Rest between wears. Store clean, completely dry and folded, away from direct sun."
        }
    }

    var delicate: Bool { [.wool, .silk, .cashmere, .viscose].contains(self) }
    var handOnly: Bool { [.silk, .cashmere].contains(self) }
    var detergent: String {
        switch self {
        case .cashmere, .wool: "Neutral wool detergent"
        case .silk: "Silk-safe detergent"
        default: "Mild liquid detergent"
        }
    }
    var dry: String { delicate ? "Dry flat in shade" : "Line dry in shade" }
}

enum WashLabel: String, CaseIterable, Codable {
    case regular = "Machine washable"
    case gentle = "Gentle cycle"
    case extraGentle = "Very gentle cycle"
    case hand = "Hand wash only"
    case prohibited = "Do not wash"
    case unknown = "Not sure"
    var machine: Bool { [.regular, .gentle, .extraGentle].contains(self) }
    var canWash: Bool { self != .prohibited && self != .unknown }
}

enum Shade: String, CaseIterable, Codable {
    case light = "Light", color = "Colored", dark = "Dark"
}

enum Soil: String, CaseIterable {
    case light = "Light", normal = "Normal", heavy = "Heavy"
}

struct CareInput: Hashable {
    var garmentID: UUID?
    var fabric = Fabric.cotton
    var shade = Shade.color
    var label = WashLabel.unknown
    var limit = 30

    init(fabric: Fabric = .cotton) { self.fabric = fabric }

    init(_ item: Garment) {
        garmentID = item.id
        fabric = item.fabric
        shade = item.shade
        label = item.label
        limit = item.limit
    }

    var restriction: String {
        label == .prohibited
        ? "The label rules out home washing. Keep the garment dry and ask a professional cleaner about the permitted treatment."
        : "Check the care tag or ask the maker before using water. For a blend, follow the most restrictive instruction."
    }
}

struct WashPlan {
    let input: CareInput
    let soil: Soil

    var byHand: Bool { input.label == .hand || input.fabric.handOnly }
    var temperature: Int {
        let sturdy = input.fabric == .cotton || input.fabric == .linen
        let warm = sturdy && input.shade == .light && soil == .heavy && input.label == .regular
        let target = soil == .light || input.shade == .dark || input.fabric == .silk ? 20 : (warm ? 40 : 30)
        return min(target, input.limit)
    }
    var cycle: String {
        if byHand { return "Hand wash" }
        if input.fabric == .wool { return "Wool cycle" }
        if input.label == .extraGentle { return "Very gentle" }
        if input.label == .gentle || input.fabric == .viscose { return "Delicates" }
        switch input.fabric {
        case .cotton: return "Cottons"
        case .polyester, .nylon: return "Synthetics"
        default: return "Gentle cycle"
        }
    }
    var extraction: String {
        if byHand { return "No extraction" }
        if input.fabric.delicate || input.label == .extraGentle { return "Very low" }
        return input.label == .regular && input.fabric == .cotton ? "Medium" : "Low"
    }
    var preparation: String {
        let load = switch input.shade {
        case .light: "Separate lights from darker dyes."
        case .color: "Group similar colors and wash new colors separately."
        case .dark: "Turn inside out and separate from light colors."
        }
        let action = switch soil {
        case .heavy: "Inspect marks and treat them before washing."
        case .normal: "Empty pockets and close zips before washing."
        case .light: "Air it first if it only needs freshening."
        }
        return "\(load) \(action)"
    }

    var advice: String {
        if byHand { return "Move gently in cool water. Rinse at a similar temperature and press water out without wringing." }
        if input.label == .extraGentle || input.fabric == .wool { return "Use a small load and minimal agitation. Check your machine manual for the gentlest suitable program." }
        return input.fabric.tip
    }
}

func degrees(_ celsius: Int, fahrenheit: Bool) -> String {
    fahrenheit ? "\(celsius * 9 / 5 + 32)°F" : "\(celsius)°C"
}
