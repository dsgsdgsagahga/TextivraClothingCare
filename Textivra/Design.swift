import SwiftUI

extension Color {
    static let paper = Color(red: 0.988, green: 0.984, blue: 0.966)
    static let forest = Color(red: 0.115, green: 0.324, blue: 0.251)
    static let textInk = Color(red: 0.102, green: 0.173, blue: 0.145)
    static let muted = Color(red: 0.35, green: 0.39, blue: 0.36)
    static let mist = Color(red: 0.891, green: 0.930, blue: 0.887)
    static let sand = Color(red: 0.948, green: 0.938, blue: 0.909)
    static let line = Color.textInk.opacity(0.115)
}

extension Font {
    static func titleFace(_ size: CGFloat = 26) -> Font {
        .system(size: size, weight: .medium, design: .serif)
    }
}

struct Rosette: View {
    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                ForEach(0..<6, id: \.self) { i in
                    Ellipse()
                        .stroke(lineWidth: side * 0.05)
                        .frame(width: side * 0.29, height: side * 0.54)
                        .offset(y: -side * 0.205)
                        .rotationEffect(.degrees(Double(i) * 60))
                }
            }
            .frame(width: side, height: side)
        }
        .accessibilityHidden(true)
    }
}

struct Press: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct RoundButton: View {
    let icon: String
    let label: String
    var filled = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .medium))
                .frame(width: 44, height: 44)
                .foregroundStyle(filled ? .white : Color.textInk)
                .background(filled ? Color.forest : .white.opacity(0.76), in: Circle())
                .overlay(Circle().stroke(Color.line, lineWidth: 0.8))
        }.accessibilityLabel(label)
    }
}

struct ActionButton: View {
    let title: String
    var icon: String? = nil
    var secondary = false
    var action: () -> Void
    @Environment(\.isEnabled) private var enabled
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                if let icon { Image(systemName: icon).imageScale(.small) }
            }
            .font(.headline)
            .frame(maxWidth: .infinity).padding(.horizontal, 12).padding(.vertical, 16)
            .foregroundStyle(secondary ? Color.forest : .white)
            .background(secondary ? Color.mist : Color.forest, in: Capsule())
            .opacity(enabled ? 1 : 0.45)
        }
    }
}

struct Page<Content: View>: View {
    var spacing: CGFloat = 22
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing, content: content)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
                .frame(maxWidth: 630)
                .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Color.paper.ignoresSafeArea())
    }
}

struct Header<Trailing: View>: View {
    var title: String
    var back = true
    @ViewBuilder var trailing: () -> Trailing
    @Environment(Navigation.self) var nav
    init(_ title: String, back: Bool = true, @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }) {
        self.title = title
        self.back = back
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 12) {
            if back { RoundButton(icon: "chevron.left", label: "Back") { nav.back() } }
            Text(title).font(.titleFace(back ? 29 : 34)).tracking(-0.7)
                .minimumScaleFactor(0.77).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            trailing()
        }.frame(minHeight: 44)
    }
}

struct SectionTitle: View {
    let title: String
    var link: String?
    var action: (() -> Void)?
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.titleFace(24)).tracking(-0.55).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 4)
            if let link, let action {
                Button(action: action) {
                    HStack(spacing: 5) {
                        Text(link)
                        Image(systemName: "chevron.right").font(.caption2.bold())
                    }.font(.subheadline.weight(.medium)).foregroundStyle(Color.forest)
                        .padding(.vertical, 6).contentShape(Rectangle())
                }
            }
        }
    }
}

struct Caption: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased()).font(.system(size: 11, weight: .bold)).tracking(1.45).foregroundStyle(Color.forest)
    }
}

struct SearchBox: View {
    @Binding var query: String
    var hint: String
    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.muted)
            TextField(hint, text: $query).submitLabel(.search)
                .autocorrectionDisabled().textInputAutocapitalization(.never)
            if !query.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { query = "" }.labelStyle(.iconOnly)
            }
        }.padding(.horizontal, 16).frame(minHeight: 50)
            .background(Color.sand, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Filters: View {
    let options: [String]
    @Binding var selected: String
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    Button { selected = option } label: {
                        Text(option).font(.subheadline.weight(.medium)).fixedSize()
                            .padding(.horizontal, 13).padding(.vertical, 11)
                            .foregroundStyle(selected == option ? .white : Color.textInk)
                            .background(selected == option ? Color.forest : Color.sand, in: Capsule())
                    }.accessibilityAddTraits(selected == option ? .isSelected : [])
                }
            }.padding(.horizontal, 20)
        }.scrollIndicators(.hidden).padding(.horizontal, -20)
    }
}

struct SelectRow<Content: View>: View {
    let label: String
    let value: String
    var asset: String? = nil
    @ViewBuilder var content: () -> Content
    var body: some View {
        Menu {
            content()
        } label: {
            HStack(spacing: 12) {
                if let asset {
                    Image(asset).resizable().scaledToFill().frame(width: 44, height: 44).clipShape(Circle()).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(label).font(.footnote).foregroundStyle(Color.muted)
                    Text(value).font(.body.weight(.medium)).multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.up.chevron.down").font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.forest)
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(14).card()
    }
}

struct CheckRow: View {
    var text: String
    var done: Bool
    var index: Int?
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle().fill(done ? Color.forest : Color.mist)
                    if done {
                        Image(systemName: "checkmark").font(.footnote.bold()).foregroundStyle(.white)
                    } else if let index {
                        Text("\(index)").font(.subheadline.weight(.medium)).foregroundStyle(Color.forest)
                    } else { Circle().stroke(Color.forest, lineWidth: 1) }
                }.frame(width: 28, height: 28)
                Text(text).font(.body).lineSpacing(3).multilineTextAlignment(.leading)
                    .padding(.vertical, 3).frame(maxWidth: .infinity, alignment: .leading)
            }.padding(.vertical, 7).contentShape(Rectangle())
        }.accessibilityValue(done ? "Completed" : "Incomplete")
    }
}

struct Hint: View {
    let text: String
    var icon = "info.circle"
    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: icon).font(.body.weight(.medium))
            Text(text).font(.subheadline).lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }.foregroundStyle(Color.forest).padding(16).background(Color.mist, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct Placeholder: View {
    let title: String
    var message = "Try another search or filter."
    var icon = "magnifyingglass"
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon).font(.largeTitle).foregroundStyle(Color.forest)
            Text(title).font(.titleFace(22))
            Text(message).font(.subheadline).foregroundStyle(Color.muted)
        }.multilineTextAlignment(.center).padding(24).frame(maxWidth: .infinity)
    }
}

extension View {
    func card(_ radius: CGFloat = 18) -> some View {
        background(.white, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Color.line, lineWidth: 0.75))
    }
    func paragraph() -> some View {
        font(.body).lineSpacing(4).foregroundStyle(Color.muted)
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    func matches(_ query: String) -> Bool { query.trimmed.isEmpty || localizedCaseInsensitiveContains(query.trimmed) }
}

let twoColumns = Array(repeating: GridItem(.flexible(), spacing: 13), count: 2)
let threeColumns = Array(repeating: GridItem(.flexible(), spacing: 11), count: 3)
