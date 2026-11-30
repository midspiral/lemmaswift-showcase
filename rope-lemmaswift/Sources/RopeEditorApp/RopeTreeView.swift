import RopeCore
import SwiftUI

struct RopeTreeNodeView: View {
  let rope: Rope<String>
  let probeOffset: Int?

  var body: some View {
    switch rope {
    case .empty:
      nodePill(title: "empty", subtitle: "h=0 · len=0", color: .secondary, highlighted: false)
    case .leaf(let elems):
      let text = elems.joined().replacingOccurrences(of: "\n", with: "↵")
      let highlighted = probeOffset.map { $0 >= 0 && $0 < elems.count } ?? false
      let localInfo = probeOffset.flatMap { i in
        (i >= 0 && i < elems.count) ? "hit[\(i)]=\"\(elems[i])\"" : nil
      }
      VStack(spacing: 3) {
        Text("\"\(text)\"")
          .font(.caption.weight(.semibold).monospaced())
          .lineLimit(1)
        Text(localInfo ?? "leaf · len=\(elems.count)")
          .font(.caption2.monospaced())
          .foregroundStyle(highlighted ? Color.orange : Color.secondary)
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .fill(highlighted ? Color.orange.opacity(0.22) : Color.teal.opacity(0.14))
      )
      .overlay(
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .strokeBorder(highlighted ? Color.orange : Color.teal.opacity(0.45), lineWidth: highlighted ? 1.8 : 1)
      )
    case .branch(let left, let right, let leftWeight, let totalLength, let height):
      let onPath = probeOffset != nil
      let goLeft = probeOffset.map { $0 < leftWeight } ?? false
      let leftProbe: Int? = onPath && goLeft ? probeOffset : nil
      let rightProbe: Int? = onPath && !goLeft ? probeOffset.map { $0 - leftWeight } : nil
      let bf = left.height - right.height
      let bfColor: Color = abs(bf) <= 1 ? .indigo : .red

      VStack(spacing: 12) {
        VStack(spacing: 2) {
          HStack(spacing: 6) {
            Text("w=\(leftWeight)")
              .font(.caption.weight(.bold).monospaced())
            Text("len=\(totalLength)")
              .font(.caption2.monospaced())
              .foregroundStyle(.secondary)
          }
          HStack(spacing: 6) {
            Text("h=\(height)")
              .font(.caption2.monospaced())
              .foregroundStyle(.secondary)
            Text("bf=\(bf >= 0 ? "+\(bf)" : "\(bf)")")
              .font(.caption2.weight(.semibold).monospaced())
              .foregroundStyle(bfColor)
          }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
          RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(onPath ? Color.orange.opacity(0.16) : Color.indigo.opacity(0.12))
        )
        .overlay(
          RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(onPath ? Color.orange : Color.indigo.opacity(0.4), lineWidth: onPath ? 1.8 : 1)
        )

        HStack(alignment: .top, spacing: 18) {
          VStack(spacing: 4) {
            Text(onPath && goLeft ? "↙ < \(leftWeight)" : "↙ L")
              .font(.caption2.monospaced())
              .foregroundStyle(onPath && goLeft ? Color.orange : Color.secondary)
            RopeTreeNodeView(rope: left, probeOffset: leftProbe)
          }
          VStack(spacing: 4) {
            Text(onPath && !goLeft ? "↘ ≥ \(leftWeight)" : "↘ R")
              .font(.caption2.monospaced())
              .foregroundStyle(onPath && !goLeft ? Color.orange : Color.secondary)
            RopeTreeNodeView(rope: right, probeOffset: rightProbe)
          }
        }
      }
    }
  }

  private func nodePill(title: String, subtitle: String, color: Color, highlighted: Bool) -> some View {
    VStack(spacing: 2) {
      Text(title).font(.caption.weight(.semibold).monospaced())
      Text(subtitle).font(.caption2.monospaced()).foregroundStyle(.secondary)
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 6)
    .background(RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.12)))
    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(color.opacity(0.35), lineWidth: 1))
  }
}
