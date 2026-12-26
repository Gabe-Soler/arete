import SwiftUI

// MARK: - /gabe-ios Flat Native Primitives

struct FlatCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AreteColor.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct SectionTitle: View {
    let title: String
    var detail: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(AreteColor.ink)
            Spacer(minLength: 8)
            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: 3) {
                        Text(actionTitle)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AreteColor.soft)
                }
                .buttonStyle(.plain)
            } else if let detail, !detail.isEmpty {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(AreteColor.soft)
            }
        }
        .padding(.horizontal, 4)
    }
}

struct HairlineDivider: View {
    var body: some View {
        Rectangle()
            .fill(AreteColor.hairline)
            .frame(height: 0.5)
    }
}

struct MacroProgressBar: View {
    let label: String
    let current: Int
    let target: Int
    let unit: String
    var tint: Color = AreteColor.ink

    private var ratio: Double {
        guard target > 0 else { return 0 }
        return min(Double(current) / Double(target), 1.0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AreteColor.ink)
                Spacer()
                HStack(spacing: 3) {
                    Text(AreteFormat.integer(current))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AreteColor.ink)
                        .contentTransition(.numericText())
                    Text("/ \(AreteFormat.integer(target)) \(unit)")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(AreteColor.soft)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AreteColor.surface)
                    Capsule()
                        .fill(tint)
                        .frame(width: max(ratio > 0 ? 8 : 0, geo.size.width * ratio))
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    func areteReveal(isVisible: Bool, delay: Double, reduceMotion: Bool) -> some View {
        self
            .opacity(isVisible ? 1 : 0)
            .offset(y: (isVisible || reduceMotion) ? 0 : 12)
            .animation(
                reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.88).delay(delay),
                value: isVisible
            )
    }
}
