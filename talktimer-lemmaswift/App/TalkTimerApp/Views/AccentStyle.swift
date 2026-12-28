import SwiftUI
import TalkTimerCore

extension PartAccent {
  var color: Color {
    switch self {
    case .indigo: Color(red: 0.39, green: 0.40, blue: 0.95)
    case .teal:   Color(red: 0.08, green: 0.72, blue: 0.65)
    case .amber:  Color(red: 0.96, green: 0.62, blue: 0.04)
    case .coral:  Color(red: 0.96, green: 0.37, blue: 0.37)
    case .mint:   Color(red: 0.20, green: 0.83, blue: 0.60)
    case .plum:   Color(red: 0.66, green: 0.33, blue: 0.97)
    }
  }

  var displayName: String {
    rawValue.capitalized
  }
}

extension PartPaceStatus {
  var tintColor: Color {
    switch self {
    case .onTrack:  Color(red: 0.16, green: 0.80, blue: 0.56)
    case .wrapUp:   Color(red: 0.98, green: 0.68, blue: 0.12)
    case .overtime: Color(red: 0.96, green: 0.28, blue: 0.32)
    }
  }

  var stageBackground: LinearGradient {
    switch self {
    case .onTrack:
      LinearGradient(
        colors: [Color(red: 0.06, green: 0.07, blue: 0.11), Color(red: 0.07, green: 0.13, blue: 0.14)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
    case .wrapUp:
      LinearGradient(
        colors: [Color(red: 0.17, green: 0.11, blue: 0.03), Color(red: 0.27, green: 0.16, blue: 0.03)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
    case .overtime:
      LinearGradient(
        colors: [Color(red: 0.24, green: 0.04, blue: 0.07), Color(red: 0.36, green: 0.05, blue: 0.08)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
    }
  }
}

extension PartCompletionVerdict {
  var label: String {
    switch self {
    case .underTime: "Too Fast"
    case .onTarget:  "On Target"
    case .overTime:  "Overtime"
    }
  }

  var color: Color {
    switch self {
    case .underTime: Color(red: 0.22, green: 0.74, blue: 0.97)
    case .onTarget:  Color(red: 0.16, green: 0.80, blue: 0.56)
    case .overTime:  Color(red: 0.96, green: 0.28, blue: 0.32)
    }
  }
}

extension SchedulePaceStatus {
  var badgeText: String {
    switch self {
    case .ahead(let seconds):
      "\(DurationFormat.clock(seconds)) ahead · Slow down"
    case .onSchedule:
      "On schedule"
    case .behind(let seconds):
      "\(DurationFormat.clock(seconds)) behind · Speed up"
    }
  }

  var badgeColor: Color {
    switch self {
    case .ahead:      Color(red: 0.22, green: 0.74, blue: 0.97)
    case .onSchedule: Color(red: 0.16, green: 0.80, blue: 0.56)
    case .behind:     Color(red: 0.96, green: 0.35, blue: 0.35)
    }
  }

  var iconName: String {
    switch self {
    case .ahead:      "hare.fill"
    case .onSchedule: "checkmark.circle.fill"
    case .behind:     "flame.fill"
    }
  }
}

extension PacingMode {
  var label: String {
    switch self {
    case .fixed:    "Fixed"
    case .rollover: "Adaptive"
    }
  }

  var descriptionText: String {
    switch self {
    case .fixed:
      "Each part keeps its planned duration while an overall badge tracks cumulative pace."
    case .rollover:
      "Time banked or overspent in earlier parts automatically rebalances remaining parts."
    }
  }
}
