import SwiftUI

enum Theme {
    static let background = Color(red: 0.035, green: 0.025, blue: 0.04)
    static let panel = Color(red: 0.07, green: 0.045, blue: 0.065)
    static let card = Color(red: 0.09, green: 0.065, blue: 0.09)
    static let red = Color(red: 0.95, green: 0.12, blue: 0.2)
    static let cyan = Color(red: 0.35, green: 0.93, blue: 0.95)
    static let yellow = Color(red: 0.98, green: 0.88, blue: 0.18)
    static func hud(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight).width(.condensed) }
}

/// Faint scan lines and a grid behind everything.
struct Scanlines: View {
    var body: some View {
        Canvas { context, size in
            for y in stride(from: 0, to: size.height, by: 3) {
                context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.white.opacity(0.018)))
            }
            for x in stride(from: 0, to: size.width, by: 48) {
                context.fill(Path(CGRect(x: x, y: 0, width: 1, height: size.height)), with: .color(Theme.red.opacity(0.05)))
            }
        }.allowsHitTesting(false)
    }
}

/// A slider drawn as slanted RAM-style cells.
struct SegmentBar: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let color: Color
    let label: String
    private let cells = 40

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                let filled = (min(max(value, range.lowerBound), range.upperBound) - range.lowerBound) / (range.upperBound - range.lowerBound)
                let width = (size.width - 6) / CGFloat(cells)
                for i in 0..<cells {
                    let x = CGFloat(i) * width
                    var cell = Path()
                    cell.move(to: CGPoint(x: x + 6, y: 2))
                    cell.addLine(to: CGPoint(x: x + width + 3, y: 2))
                    cell.addLine(to: CGPoint(x: x + width - 3, y: size.height - 2))
                    cell.addLine(to: CGPoint(x: x, y: size.height - 2))
                    cell.closeSubpath()
                    let on = filled > 0 && Double(i) < filled * Double(cells)
                    context.fill(cell, with: .color(on ? color : Color.white.opacity(0.08)))
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let part = min(max(drag.location.x / geo.size.width, 0), 1)
                let raw = range.lowerBound + Double(part) * (range.upperBound - range.lowerBound)
                value = (raw / step).rounded() * step
            })
            .shadow(color: color.opacity(0.45), radius: 5)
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
    var color = Theme.cyan
    func body(content: Content) -> some View {
        content.textFieldStyle(.plain).font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(color)
            .multilineTextAlignment(.trailing).padding(.horizontal, 10).padding(.vertical, 5)
            .background(color.opacity(0.08), in: Cut(size: 7))
            .overlay(Cut(size: 7).stroke(color.opacity(0.5), lineWidth: 1))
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
                    Text(title).font(Theme.hud(11)).foregroundStyle(Theme.cyan)
                    Text(options.first { $0.id == selection }?.name.uppercased() ?? "EMPTY").font(Theme.hud(15, .heavy)).lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.down").foregroundStyle(Theme.red)
            }
            .padding(10).frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.white.opacity(0.04), in: Cut())
            .overlay(Cut().stroke(Theme.cyan.opacity(0.35), lineWidth: 1))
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
                            Text(option.name.uppercased()).font(Theme.hud(14))
                                .foregroundStyle(option.id == selection ? Color.black : .white)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).padding(.vertical, 6)
                                .background(option.id == selection ? Theme.cyan : .clear)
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

/// A rectangle with two cut corners.
struct Cut: Shape {
    var size: CGFloat = 10
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - size, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY + size))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + size, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY - size))
            p.closeSubpath()
        }
    }
}

struct NeonButton: ButtonStyle {
    var color = Theme.red
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.hud(14, .heavy))
            .padding(.horizontal, 18).padding(.vertical, 9)
            .foregroundStyle(.white)
            .background(color.opacity(configuration.isPressed ? 0.6 : 0.85), in: Cut(size: 9))
            .shadow(color: color.opacity(enabled ? 0.6 : 0), radius: 8)
            .opacity(enabled ? 1 : 0.35)
            .contentShape(Rectangle())
    }
}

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
                        .shadow(color: Theme.red, radius: 0, x: -2).shadow(color: Theme.cyan, radius: 0, x: 2)
                    Text(subtitle).font(.system(.callout, design: .monospaced)).foregroundStyle(Theme.cyan)
                }.padding(22)
            }
            .overlay(alignment: .bottom) { Theme.red.frame(height: 2) }
    }
}

struct Card<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Theme.red.frame(width: 4, height: 18)
                Text(title.uppercased()).font(Theme.hud(17, .heavy)).tracking(2).foregroundStyle(Theme.red)
                Rectangle().fill(LinearGradient(colors: [Theme.red.opacity(0.6), .clear], startPoint: .leading, endPoint: .trailing)).frame(height: 1)
            }
            content
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card.opacity(0.92), in: Cut(size: 18))
        .overlay(Cut(size: 18).stroke(Theme.red.opacity(0.35), lineWidth: 1))
        .overlay(alignment: .bottomTrailing) { Theme.cyan.frame(width: 28, height: 2) }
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
                Image(systemName: icon).font(.title3).frame(width: 26).foregroundStyle(isOn ? Theme.cyan : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title.uppercased()).font(Theme.hud(14, .heavy)).lineLimit(1)
                    if let detail { Text(detail).font(.caption2).foregroundStyle(.secondary).lineLimit(2) }
                }
                Spacer(minLength: 0)
            }
            .padding(10).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(isOn ? Theme.cyan.opacity(0.14) : Color.white.opacity(0.04), in: Cut())
            .overlay(Cut().stroke(isOn ? Theme.cyan : Color.white.opacity(0.1), lineWidth: 1))
            .shadow(color: isOn ? Theme.cyan.opacity(0.35) : .clear, radius: 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
