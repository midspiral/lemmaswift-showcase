import SwiftUI

enum SayingsTheme {
  static let accent = Color(red: 0.78, green: 0.43, blue: 0.16) // Warm terracotta-amber
  static let quietTint = Color(red: 0.32, green: 0.38, blue: 0.62) // Evening indigo
  static let verifiedGreen = Color(red: 0.19, green: 0.56, blue: 0.37)

  static var cardBackground: Color {
    #if os(macOS)
    Color(nsColor: .controlBackgroundColor)
    #else
    Color(uiColor: .secondarySystemGroupedBackground)
    #endif
  }

  static var canvasBackground: Color {
    #if os(macOS)
    Color(nsColor: .windowBackgroundColor)
    #else
    Color(uiColor: .systemGroupedBackground)
    #endif
  }
}

struct TagPill: View {
  let tag: String
  var selected: Bool = false
  var interactive: Bool = false

  var body: some View {
    Text("#\(tag)")
      .font(.caption.weight(.medium))
      .padding(.horizontal, 10)
      .padding(.vertical, 5)
      .background(
        Capsule()
          .fill(selected ? SayingsTheme.accent : SayingsTheme.accent.opacity(0.12))
      )
      .foregroundStyle(selected ? .white : SayingsTheme.accent)
      .contentShape(Capsule())
  }
}

struct StatBadge: View {
  let label: String
  let value: String
  let systemImage: String
  var tint: Color = SayingsTheme.accent

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Label(label, systemImage: systemImage)
        .font(.caption2.weight(.semibold))
        .foregroundStyle(.secondary)
        .lineLimit(1)
      Text(value)
        .font(.subheadline.weight(.semibold).monospacedDigit())
        .foregroundStyle(tint)
        .lineLimit(1)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(10)
    .background(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .fill(SayingsTheme.cardBackground)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
    )
  }
}

struct CardSurface<Content: View>: View {
  @ViewBuilder let content: Content

  var body: some View {
    content
      .padding(16)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        RoundedRectangle(cornerRadius: 18, style: .continuous)
          .fill(SayingsTheme.cardBackground)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 18, style: .continuous)
          .strokeBorder(.primary.opacity(0.07), lineWidth: 1)
      )
  }
}

struct FloatingToast: View {
  let message: String

  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: "checkmark.circle.fill")
        .foregroundStyle(SayingsTheme.verifiedGreen)
      Text(message)
        .font(.subheadline.weight(.medium))
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 10)
    .background(.ultraThinMaterial, in: Capsule())
    .overlay(Capsule().strokeBorder(.primary.opacity(0.12), lineWidth: 1))
    .shadow(color: .black.opacity(0.14), radius: 12, y: 4)
  }
}
