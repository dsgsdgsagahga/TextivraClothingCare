import SwiftUI

enum MarkGroup: String, CaseIterable {
    case wash = "Washing", bleach = "Bleaching", dry = "Drying", iron = "Ironing", clean = "Professional"
    var tint: Color {
        switch self {
        case .wash: .mist
        case .bleach: Color(red: 0.97, green: 0.91, blue: 0.83)
        case .dry: Color(red: 0.86, green: 0.92, blue: 0.95)
        case .iron: Color(red: 0.95, green: 0.89, blue: 0.87)
        case .clean: Color(red: 0.92, green: 0.90, blue: 0.97)
        }
    }
}

struct CareMark: Hashable, Identifiable {
    let group: MarkGroup
    let name: String
    let meaning: String
    var number = 0
    var bars = 0
    var crossed = false
    var detail = ""
    var id: String { name }

    static let all: [CareMark] = {
        var marks: [CareMark] = [30, 40, 50, 60, 70, 95].map { n in
            CareMark(group: .wash, name: "Wash at \(n)°C", meaning: "Use a normal cycle up to \(n)°C (\(degrees(n, fahrenheit: true))).", number: n)
        }
        marks.insert(CareMark(group: .wash, name: "Gentle wash at 30°C", meaning: "One bar means a lighter load and a shorter extraction cycle.", number: 30, bars: 1), at: 1)
        marks.insert(CareMark(group: .wash, name: "Very gentle wash at 30°C", meaning: "Two bars mean minimal agitation and a small load.", number: 30, bars: 2), at: 2)
        marks.insert(CareMark(group: .wash, name: "Hand wash", meaning: "Wash gently by hand. Press out water without twisting.", detail: "hand"), at: 3)
        marks.insert(CareMark(group: .wash, name: "Do not wash", meaning: "Avoid home washing, even by hand. Ask a cleaner.", crossed: true), at: 4)
        marks += [40, 60].map { n in
            CareMark(group: .wash, name: "Gentle wash at \(n)°C", meaning: "Choose a mild cycle at or below \(n)°C. Avoid a high-speed extraction cycle.", number: n, bars: 1)
        }
        marks += [
            .init(group: .wash, name: "Very gentle wash at 40°C", meaning: "Use a very mild program up to 40°C with very little movement.", number: 40, bars: 2),
            .init(group: .bleach, name: "Any bleach", meaning: "The fabric allows oxygen or chlorine bleach. Use just one product and follow its directions."),
            .init(group: .bleach, name: "Oxygen bleach only", meaning: "Use only a non-chlorine oxygen bleach suitable for the garment.", detail: "stripes"),
            .init(group: .bleach, name: "Do not bleach", meaning: "Avoid all bleach, including products with oxygen bleach.", crossed: true),
            .init(group: .dry, name: "Tumble dry low", meaning: "Select a reduced heat setting. The outlet air temperature should stay at or below 60°C.", number: 1),
            .init(group: .dry, name: "Tumble dry normal", meaning: "A normal tumble cycle is allowed, up to 80°C at the dryer outlet.", number: 2),
            .init(group: .dry, name: "Do not tumble dry", meaning: "Skip the dryer and check for a natural drying instruction.", crossed: true),
            .init(group: .dry, name: "Line dry", meaning: "Hang on a line after removing excess water.", detail: "line"),
            .init(group: .dry, name: "Dry flat", meaning: "Lay the garment on a flat surface and gently restore its shape.", detail: "flat"),
            .init(group: .dry, name: "Drip line dry", meaning: "Hang while still wet and let water drain naturally. Skip the extraction cycle.", detail: "drip"),
            .init(group: .dry, name: "Drip flat dry", meaning: "Lay flat to dry without machine extraction or wringing.", detail: "drip flat"),
            .init(group: .dry, name: "Line dry in shade", meaning: "Hang away from direct sun to protect the color.", detail: "line shade"),
            .init(group: .dry, name: "Dry flat in shade", meaning: "Reshape on a level surface away from direct sunlight.", detail: "flat shade"),
            .init(group: .iron, name: "Cool iron", meaning: "Choose the one-dot setting on your iron. Keep steam off for sensitive fibers.", number: 1),
            .init(group: .iron, name: "Warm iron", meaning: "Use the two-dot setting. A pressing cloth helps prevent shiny marks.", number: 2),
            .init(group: .iron, name: "Hot iron", meaning: "A three-dot setting is allowed. Avoid direct contact with trims or prints.", number: 3),
            .init(group: .iron, name: "Do not iron", meaning: "Avoid pressing and steaming. Smooth wrinkles by hand while drying if allowed.", crossed: true),
            .init(group: .clean, name: "Professional dry cleaning · P", meaning: "A cleaner can use a P process, which includes certain solvents also permitted under F.", detail: "P"),
            .init(group: .clean, name: "Professional dry cleaning · F", meaning: "Show the cleaner this mark. Only specific hydrocarbon solvents are permitted.", detail: "F"),
            .init(group: .clean, name: "Professional wet cleaning", meaning: "A specialist can use a controlled wet process. This does not authorize home washing.", detail: "W"),
            .init(group: .clean, name: "Do not dry clean", meaning: "Avoid solvent dry cleaning. Check the washing and wet cleaning symbols.", crossed: true),
            .init(group: .clean, name: "Do not wet clean", meaning: "Professional wet cleaning is ruled out. Check the tub symbol separately for home washing.", crossed: true, detail: "W")
        ]
        return marks
    }()

    func matches(_ text: String) -> Bool { "\(group.rawValue) \(name) \(meaning)".matches(text) }

    var input: CareInput {
        var result = CareInput()
        result.limit = number > 0 ? number : 30
        result.label = crossed ? .prohibited : detail == "hand" ? .hand : bars == 2 ? .extraGentle : bars == 1 ? .gentle : .regular
        return result
    }
}

struct MarkDrawing: View {
    let mark: CareMark

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 60
            context.scaleBy(x: scale, y: scale)
            let ink = GraphicsContext.Shading.color(.textInk)
            let style = StrokeStyle(lineWidth: 3.1, lineCap: .round, lineJoin: .round)
            func line(_ p: [CGPoint]) {
                var path = Path()
                path.addLines(p)
                context.stroke(path, with: ink, style: style)
            }
            func label(_ text: String, _ y: CGFloat, _ font: CGFloat) {
                context.draw(Text(text).font(.system(size: font, weight: .semibold)).foregroundColor(.textInk), at: CGPoint(x: 30, y: y))
            }
            func dots(_ y: CGFloat) {
                for i in 0..<mark.number {
                    let x = 30 + CGFloat(2 * i - mark.number + 1) * 5.3
                    context.fill(Path(ellipseIn: CGRect(x: x - 3.2, y: y - 3.2, width: 6.4, height: 6.4)), with: ink)
                }
            }
            switch mark.group {
            case .wash:
                line([.init(x: 4,y: 11),.init(x: 11,y: 45),.init(x: 49,y: 45),.init(x: 56,y: 11)])
                var water = Path()
                water.move(to: .init(x: 6,y: 20))
                for i in 0..<4 {
                    water.addQuadCurve(to: .init(x: 18+i*12,y: 20), control: .init(x: 12+i*12,y: i.isMultiple(of: 2) ? 13 : 27))
                }
                context.stroke(water, with: ink, style: style)
                if mark.number > 0 { label("\(mark.number)", 33, 18) }
                if mark.detail == "hand" {
                    var palm = context
                    palm.translateBy(x: 32, y: 19)
                    palm.rotate(by: .degrees(209))
                    let hand = Image(systemName: "hand.raised.fill").renderingMode(.template)
                    var resolved = palm.resolve(hand)
                    resolved.shading = ink
                    palm.draw(resolved, in: CGRect(x: -13, y: -19, width: 26, height: 38))
                }
                for i in 0..<mark.bars {
                    line([.init(x: 10,y: 51+6*i),.init(x: 50,y: 51+6*i)])
                }
            case .bleach:
                line([.init(x: 30,y: 7),.init(x: 56,y: 51),.init(x: 4,y: 51),.init(x: 30,y: 7)])
                if mark.detail == "stripes" {
                    for i in 0..<2 { line([.init(x: 16+i*13,y: 51), .init(x: 36+i*7,y: 18+i*11)]) }
                }
            case .dry:
                context.stroke(Path(CGRect(x: 6, y: 6, width: 48, height: 48)), with: ink, style: style)
                if mark.detail.isEmpty {
                    context.stroke(Path(ellipseIn: CGRect(x: 8, y: 8, width: 44, height: 44)), with: ink, style: style)
                    dots(30)
                } else {
                    if mark.detail.contains("shade") { line([.init(x: 6,y: 23),.init(x: 23,y: 6)]) }
                    let positions = mark.detail.contains("drip") ? [25,35] : [30]
                    for pos in positions {
                        if mark.detail.contains("flat") { line([.init(x: 6,y: pos),.init(x: 54,y: pos)]) }
                        else { line([.init(x: pos,y: 6),.init(x: pos,y: 54)]) }
                    }
                }
            case .iron:
                var path = Path()
                path.move(to: .init(x: 11,y: 11))
                path.addLines([.init(x: 47,y: 11),.init(x: 55,y: 47),.init(x: 4,y: 47)])
                path.addQuadCurve(to: .init(x: 26,y: 24),control: .init(x: 7,y: 24))
                path.addLine(to: .init(x: 49,y: 24))
                context.stroke(path, with: ink, style: style)
                dots(36)
            case .clean:
                context.stroke(Path(ellipseIn: CGRect(x: 6, y: 6, width: 48, height: 48)), with: ink, style: style)
                label(mark.detail, 30, 28)
            }
            if mark.crossed {
                line([.init(x: 5,y: 5),.init(x: 55,y: 55)])
                line([.init(x: 55,y: 5),.init(x: 5,y: 55)])
            }
        }.aspectRatio(1, contentMode: .fit).accessibilityHidden(true)
    }
}

struct MarkRow: View {
    let mark: CareMark
    @Environment(Navigation.self) var nav
    var body: some View {
        Button { nav.push(.symbol(mark)) } label: {
            HStack(spacing: 14) {
                MarkDrawing(mark: mark).frame(width: 40, height: 40)
                    .padding(12).background(mark.group.tint, in: RoundedRectangle(cornerRadius: 15))
                VStack(alignment: .leading, spacing: 5) {
                    Text(mark.name).font(.headline)
                    Text(mark.meaning).font(.subheadline).fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.muted)
                }.multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Color.muted)
            }.padding(12).card()
        }
    }
}

struct SymbolsView: View {
    @State private var query = ""
    @State private var filter = "All"
    var body: some View {
        Page(spacing: 18) {
            Header("Care symbols")
            SearchBox(query: $query, hint: "Search symbols or temperatures")
            Filters(options: ["All"] + MarkGroup.allCases.map(\.rawValue), selected: $filter)
            let matches = CareMark.all.filter { ($0.group.rawValue == filter || filter == "All") && $0.matches(query) }
            if matches.isEmpty { Placeholder(title: "No symbols found") }
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(MarkGroup.allCases, id: \.self) { group in
                    let marks = matches.filter { $0.group == group }
                    if !marks.isEmpty {
                        SectionTitle(title: group.rawValue).padding(.top, 4)
                        ForEach(marks) { mark in MarkRow(mark: mark) }
                    }
                }
            }
        }
    }
}

struct SymbolDetail: View {
    let mark: CareMark
    @Environment(Navigation.self) var nav
    var body: some View {
        Page {
            Header("Symbol guide")
            MarkDrawing(mark: mark).frame(width: 123,height: 123).padding(.vertical, 38)
                .frame(maxWidth: .infinity).background(mark.group.tint, in: RoundedRectangle(cornerRadius: 24))
            VStack(alignment: .leading, spacing: 10) {
                Caption(mark.group.rawValue)
                Text(mark.name).font(.titleFace(30))
                Text(mark.meaning).paragraph()
            }
            Hint(text: "A cross rules out a process. Bars under a tub or circle reduce the intensity. More dots indicate a higher heat setting.")
            if mark.group == .wash && !mark.crossed {
                ActionButton(title: "Use in wash planner", icon: "arrow.right") { nav.push(.wash(mark.input)) }
            }
        }
    }
}
