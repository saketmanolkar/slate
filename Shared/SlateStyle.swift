import SwiftUI

struct SlateStyle {
    let canvas: Color
    let panel: Color
    let ink: Color
    static let orange = Color(red: 1, green: 0.314, blue: 0.082)

    init(_ scheme: ColorScheme) {
        let bone = Color(red: 0.929, green: 0.918, blue: 0.886)
        let charcoal = Color(red: 0.098, green: 0.098, blue: 0.086)
        canvas = scheme == .dark ? charcoal : bone
        ink = scheme == .dark ? bone : charcoal
        panel = scheme == .dark
            ? Color(red: 0.161, green: 0.161, blue: 0.149)
            : Color(red: 0.882, green: 0.871, blue: 0.835)
    }
}

/// Working mark from the prototype, drawn at the display's native scale.
struct SlateMark: Shape {
    func path(in rect: CGRect) -> Path {
        var petal = Path()
        petal.move(to: .zero)
        petal.addLine(to: CGPoint(x: -4, y: -23))
        petal.addLine(to: CGPoint(x: 1, y: -18))
        petal.addLine(to: CGPoint(x: 3, y: -8))
        petal.closeSubpath()
        let scale = min(rect.width, rect.height) / 50
        let base = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: scale, y: scale)
        var result = Path()
        for i in 0..<16 {
            result.addPath(petal, transform: base.rotated(by: CGFloat(i) * .pi / 8))
        }
        return result
    }
}

struct FilmHeading: View {
    var size: CGFloat
    @EnvironmentObject private var session: FilmSession

    var body: some View {
        HStack {
            Text(session.film?.title ?? "")
                .font(.system(size: size, weight: .heavy))
                .tracking(-size * 0.07)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Spacer(minLength: 8)
            SlateMark().fill(SlateStyle.orange)
                .frame(width: size * 0.62, height: size * 0.62)
                .accessibilityHidden(true)
        }
    }
}

struct SceneLabel: View {
    let scene: FilmScene
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 10 : 16) {
            Text(scene.number)
                .font(compact ? .title3 : .largeTitle)
                .fontWeight(.light)
                .monospacedDigit()
            VStack(alignment: .leading, spacing: 3) {
                Text(scene.name).fontWeight(.semibold)
                Text(scene.setting).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct FoundationNotice: View {
    let title: String
    let symbol: String
    var detail: String = ""

    var body: some View {
        ContentUnavailableView(title, systemImage: symbol,
            description: Text([detail, "Coming in a later phase"]
                .filter { !$0.isEmpty }.joined(separator: "\n")))
    }
}
