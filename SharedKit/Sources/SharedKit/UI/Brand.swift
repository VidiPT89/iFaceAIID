import SwiftUI

/// The app's logo, the same as its icon. Decorative: the name goes beside it.
struct LogoView: View {
    let size: CGFloat

    var body: some View {
        Image("Logo", bundle: .module)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// The name as in the logo, in two colours.
struct Wordmark: View {
    var accent = Palette.accentText

    var body: some View {
        (Text(verbatim: "iFace") + Text(verbatim: "AIID").foregroundColor(accent))
            .fontWeight(.semibold)
            .lineLimit(1)
            .accessibilityLabel("iFaceAIID")
    }
}
