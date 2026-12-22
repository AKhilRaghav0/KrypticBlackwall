import SwiftUI

/// What a finished save reports back.
struct Receipt {
    let path: String
    let log: [String]
    var name: String { (path as NSString).lastPathComponent }
}

/// Covers the window while a save is written, and afterwards says what happened.
struct Popups: View {
    @EnvironmentObject var model: Model

    var body: some View {
        ZStack {
            if model.writing || model.receipt != nil || model.message != nil {
                Soft(radius: 24).fill(Color.black.opacity(0.72)).transition(.opacity)
                Group {
                    if model.writing { Writing() }
                    else if let receipt = model.receipt { Done(receipt: receipt) }
                    else if let message = model.message { Notice(message: message) }
                }
                .frame(width: 400)
                .background(Theme.panel, in: Soft(radius: 26))
                .overlay(Soft(radius: 26).stroke(Color.white.opacity(0.14), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 30, y: 14)
                .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.35), value: model.writing)
        .animation(.spring(duration: 0.35), value: model.receipt?.path)
        .animation(.spring(duration: 0.35), value: model.message)
    }
}

/// The engine reports no progress, so this shows activity and the time taken, never a made-up percentage.
private struct Writing: View {
    @State private var started = Date()

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(started)
            VStack(spacing: 16) {
                art("logo").resizable().scaledToFit().frame(width: 92, height: 92)
                    .scaleEffect(1 + 0.05 * sin(t * 4))
                Text("WRITING SAVE").font(Theme.wide(20))
                Canvas { context, size in
                    let count = 40, gap = size.width / CGFloat(count)
                    let head = (t * 26).truncatingRemainder(dividingBy: Double(count + 14))
                    for i in 0..<count {
                        let behind = head - Double(i)
                        let glow = behind >= 0 && behind < 14 ? 1 - behind / 14 : 0
                        let tick = Path(roundedRect: CGRect(x: CGFloat(i) * gap, y: 0, width: 4, height: size.height), cornerRadius: 2)
                        context.fill(tick, with: .color(Color.white.opacity(0.09)))
                        context.fill(tick, with: .color(Theme.warm(Double(i) / Double(count)).opacity(glow)))
                    }
                }
                .frame(height: 30)
                Text("Making a new save, then reading it back to check it.\n\(Int(t)) s. Your original is not touched.")
                    .font(.system(size: 12)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(28)
        }
    }
}

private struct Done: View {
    @EnvironmentObject var model: Model
    let receipt: Receipt

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("SAVE CREATED").font(Theme.wide(22))
                    Spacer()
                    Image(systemName: "checkmark").font(.system(size: 26, weight: .black))
                }
                Theme.ink.frame(height: 1.5)
                Text(receipt.name).font(Theme.wide(13)).textSelection(.enabled)
            }
            .padding(22).foregroundStyle(Theme.ink)
            .background(Theme.orange, in: Soft(radius: 22))
            .padding(6)

            VStack(alignment: .leading, spacing: 8) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(receipt.log.enumerated()), id: \.offset) { _, line in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                RoundedRectangle(cornerRadius: 1).fill(Theme.red).frame(width: 3, height: 10)
                                Text(line.prefix(1).uppercased() + line.dropFirst()).font(.system(size: 12.5))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: min(150, CGFloat(receipt.log.count) * 24))
                Text("In the game, open Load Game and pick this save. Your other saves were not changed.")
                    .font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button("Show in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: receipt.path)])
                    }.buttonStyle(NeonButton(color: .quiet))
                    Spacer()
                    Button("Done") { model.receipt = nil }.buttonStyle(NeonButton()).keyboardShortcut(.defaultAction)
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 22).padding(.vertical, 14)
        }
    }
}

private struct Notice: View {
    @EnvironmentObject var model: Model
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                art("logo").resizable().scaledToFit().frame(width: 34, height: 34)
                Text("KRYPTIC BLACKWALL").font(Theme.wide(13))
            }
            ScrollView {
                Text(message).font(.system(size: 13)).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
            }
            .frame(maxHeight: 160).fixedSize(horizontal: false, vertical: true)
            HStack { Spacer(); Button("OK") { model.message = nil }.buttonStyle(NeonButton()).keyboardShortcut(.defaultAction) }
        }
        .padding(22)
    }
}
