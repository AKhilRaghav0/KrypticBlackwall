import SwiftUI

enum Theme {
    static let background = Color(white: 0.043)
    static let panel = Color(white: 0.095)
    static let red = Color(red: 0.73, green: 0.32, blue: 0.29)      // rust
    static let orange = Color(red: 0.878, green: 0.631, blue: 0.369) // sand, #E0A15E
    static let sage = Color(red: 0.40, green: 0.535, blue: 0.385)
    static let steel = Color(white: 0.59)
    static let cream = Color(red: 0.93, green: 0.91, blue: 0.87)
    static let ink = Color(white: 0.085)
    static let yellow = Color(red: 0.95, green: 0.79, blue: 0.36)
    static let line = Color.white.opacity(0.09)
    /// From rust to yellow, for the filled ticks of a bar.
    static func warm(_ t: Double) -> Color { Color(red: 0.73 + 0.22 * t, green: 0.32 + 0.47 * t, blue: 0.29 + 0.07 * t) }
    static func hud(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight) }
    static func wide(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy).width(.expanded) }
}

/// A slider drawn as slanted RAM-style cells.
struct SegmentBar: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let color: Color
    let label: String
    var track = Color.white.opacity(0.1)

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                let filled = (min(max(value, range.lowerBound), range.upperBound) - range.lowerBound) / (range.upperBound - range.lowerBound)
                let cells = max(8, Int(size.width / 8))
                let gap = size.width / CGFloat(cells)
                for i in 0..<cells {
                    let tick = Path(roundedRect: CGRect(x: CGFloat(i) * gap, y: 1, width: min(4, gap - 2), height: size.height - 2), cornerRadius: 2)
                    let on = filled > 0 && Double(i) < filled * Double(cells)
                    let warm = color == Theme.red ? Theme.warm(Double(i) / Double(cells)) : color
                    context.fill(tick, with: .color(on ? warm : track))
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let part = min(max(drag.location.x / geo.size.width, 0), 1)
                let raw = range.lowerBound + Double(part) * (range.upperBound - range.lowerBound)
                value = (raw / step).rounded() * step
            })
        }
        .frame(height: 20)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue("\(Int(value))")
        .accessibilityAdjustableAction { direction in
            value = min(max(value + (direction == .increment ? step : -step), range.lowerBound), range.upperBound)
        }
    }
}

struct HudField: ViewModifier {
    var color = Theme.orange
    func body(content: Content) -> some View {
        content.textFieldStyle(.plain).font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(color)
            .multilineTextAlignment(.trailing).padding(.horizontal, 10).padding(.vertical, 5)
            .background(color.opacity(0.08), in: Soft(radius: 7))
            .overlay(Soft(radius: 7).stroke(color.opacity(0.5), lineWidth: 1))
    }
}

/// A drop-down that matches the rest of the interface.
struct HudPicker: View {
    let title: String
    let options: [(id: String, name: String)]
    @Binding var selection: String
    @State private var open = false
    @State private var search = ""

    private var shown: [(id: String, name: String)] {
        search.isEmpty ? options : options.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        Button { open = true } label: {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title.capitalized).font(Theme.hud(11)).foregroundStyle(Theme.orange)
                    Text(options.first { $0.id == selection }?.name ?? "Empty").font(Theme.hud(14)).lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.down").foregroundStyle(Theme.red)
            }
            .padding(10).frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.white.opacity(0.04), in: Soft())
            .overlay(Soft().stroke(Theme.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $open, arrowEdge: .bottom) {
            VStack(spacing: 0) {
            if options.count > 20 {
                TextField("Search…", text: $search).textFieldStyle(.plain).font(Theme.hud(14)).padding(10).background(Color.white.opacity(0.06))
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(shown, id: \.id) { option in
                        Button { selection = option.id; open = false } label: {
                            Text(option.name).font(Theme.hud(13))
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).padding(.vertical, 6)
                                .background(option.id == selection ? Theme.red : .clear)
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }.padding(6)
            }
            }
            .frame(width: 260, height: 340).background(Theme.panel)
        }
    }
}

struct Soft: Shape {
    var radius: CGFloat = 12
    func path(in r: CGRect) -> Path { Path(roundedRect: r, cornerRadius: radius, style: .continuous) }
}

struct NeonButton: ButtonStyle {
    var color = Theme.red
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.hud(13))
            .padding(.horizontal, 16).padding(.vertical, 8)
            .foregroundStyle(.white)
            .background(color.opacity(configuration.isPressed ? 0.65 : 1), in: Soft(radius: 8))
            .overlay(Soft(radius: 8).stroke(Theme.line, lineWidth: 1))
            .opacity(enabled ? 1 : 0.4)
            .contentShape(Rectangle())
    }
}

/// The dim grey used by secondary buttons.
extension Color { static let quiet = Color.white.opacity(0.08) }

struct Banner: View {
    let title, subtitle: String
    var height: CGFloat = 170
    private static let art = Bundle.main.url(forResource: "banner", withExtension: "jpg").flatMap { NSImage(contentsOf: $0) }

    var body: some View {
        Color.black
            .overlay(alignment: .trailing) {
                if let art = Self.art { Image(nsImage: art).resizable().scaledToFill() }
            }
            .frame(height: height).clipped()
            .overlay { LinearGradient(colors: [.black.opacity(0.85), .clear], startPoint: .leading, endPoint: .center) }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 28, weight: .black, design: .monospaced))
                        .shadow(color: Theme.red, radius: 0, x: -2).shadow(color: Theme.orange, radius: 0, x: 2)
                    Text(subtitle).font(.system(.callout, design: .monospaced)).foregroundStyle(Theme.orange)
                }.padding(22)
            }
            .overlay(alignment: .bottom) { Theme.red.frame(height: 2) }
    }
}

extension View {
    /// The rounded translucent panel every section sits on.
    func panel(_ padding: CGFloat = 18) -> some View {
        self.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel.opacity(0.82), in: Soft(radius: 22))
            .overlay(Soft(radius: 22).stroke(Theme.line, lineWidth: 1))
    }
}

struct Card<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Capsule().fill(Theme.red).frame(width: 4, height: 18)
                Text(title).font(Theme.hud(17, .bold))
            }
            content
        }
        .panel()
    }
}

/// A tappable on/off tile that glows when on.
struct Tile: View {
    let title: String
    var detail: String?
    let icon: String
    @Binding var isOn: Bool
    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.title3).frame(width: 26).foregroundStyle(isOn ? Theme.red : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.hud(13)).lineLimit(1)
                    if let detail { Text(detail).font(.caption2).foregroundStyle(.secondary).lineLimit(2) }
                }
                Spacer(minLength: 0)
            }
            .padding(10).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(isOn ? Theme.red.opacity(0.2) : Color.white.opacity(0.04), in: Soft())
            .overlay(Soft().stroke(isOn ? Theme.red : Theme.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

extension Color {
    /// Blends towards another colour. `Color.mix` needs macOS 15, and the app supports 14.
    func mix(_ other: Color, _ amount: Double) -> Color {
        let a = NSColor(self).usingColorSpace(.sRGB)!, b = NSColor(other).usingColorSpace(.sRGB)!
        func blend(_ x: CGFloat, _ y: CGFloat) -> Double { Double(x + (y - x) * amount) }
        return Color(red: blend(a.redComponent, b.redComponent), green: blend(a.greenComponent, b.greenComponent),
                     blue: blend(a.blueComponent, b.blueComponent))
    }
}
