import SwiftUI

/// The logo and sidebar icons, cut from the artwork in app/art.
func art(_ name: String) -> Image {
    Image(nsImage: Bundle.main.url(forResource: name, withExtension: "png").flatMap(NSImage.init(contentsOf:)) ?? NSImage())
}

struct Glyph: View {
    let page: Page

    private var name: String { page == .saves ? "saves" : page.rawValue.lowercased() }

    var body: some View {
        art("icon-" + name).renderingMode(.template).resizable().scaledToFit().accessibilityHidden(true)
    }
}
