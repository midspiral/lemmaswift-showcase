import Foundation

/// Duration formatting helpers and starter talk templates.
/// Kept in `compilationSources` because string formatting uses interpolation,
/// while all domain objects are constructed through verified smart constructors.
public enum DurationFormat {
  /// Formats a non-negative duration as `M:SS` (or `H:MM:SS` for >= 1 hour).
  public static func clock(_ seconds: Int) -> String {
    let magnitude = abs(seconds)
    let hours = magnitude / 3600
    let minutes = (magnitude % 3600) / 60
    let secs = magnitude % 60
    let body: String
    if hours > 0 {
      body = String(format: "%d:%02d:%02d", hours, minutes, secs)
    } else {
      body = String(format: "%d:%02d", minutes, secs)
    }
    return seconds < 0 ? "-\(body)" : body
  }

  /// Formats a signed countdown readout: `2:14` when remaining >= 0, `+0:18` when overtime (< 0).
  public static func countdown(remainingSeconds: Int) -> String {
    if remainingSeconds < 0 {
      return "+\(clock(-remainingSeconds))"
    }
    return clock(remainingSeconds)
  }

  /// Formats a signed delta (`+0:42` or `-0:25` or `0:00`).
  public static func signedDelta(_ seconds: Int) -> String {
    if seconds > 0 {
      return "+\(clock(seconds))"
    }
    if seconds < 0 {
      return "-\(clock(-seconds))"
    }
    return "0:00"
  }
}

/// Built-in starter talk templates constructed via verified smart constructors.
public enum TalkPresets {
  private static func part(
    _ title: String,
    notes: String,
    seconds: Int,
    accent: PartAccent
  ) -> TalkPart {
    // Verified smart constructor guarantees every preset part satisfies `isValid`.
    do {
      return try TalkPart.makeWithDefaults(
        id: UUID(),
        title: title,
        notes: notes,
        plannedSeconds: seconds,
        accent: accent
      )
    } catch {
      preconditionFailure("Invalid preset part duration: \(seconds)")
    }
  }

  private static func plan(
    title: String,
    parts: [TalkPart],
    targetSlotSeconds: Int?,
    pacingMode: PacingMode,
    tolerance: Int
  ) -> TalkPlan {
    do {
      return try TalkPlan.make(
        id: UUID(),
        title: title,
        parts: parts,
        targetSlotSeconds: targetSlotSeconds,
        pacingMode: pacingMode,
        scheduleToleranceSeconds: tolerance
      )
    } catch {
      preconditionFailure("Invalid preset plan: \(error)")
    }
  }

  /// 5-minute Lightning Talk (Adaptive Rollover enabled).
  public static func lightningTalk() -> TalkPlan {
    plan(
      title: "⚡ Lightning Talk",
      parts: [
        part("Hook & Premise", notes: "Start with one vivid question", seconds: 45, accent: .indigo),
        part("Core Insight", notes: "Show the key before/after", seconds: 105, accent: .teal),
        part("Live Demo", notes: "Walk through one crisp flow", seconds: 90, accent: .amber),
        part("Takeaway & CTA", notes: "Leave the QR code on screen", seconds: 60, accent: .coral),
      ],
      targetSlotSeconds: 300,
      pacingMode: .rollover,
      tolerance: 15
    )
  }

  /// 20-minute Conference Talk (Fixed part targets + cumulative pace alerts).
  public static func conferenceTalk() -> TalkPlan {
    plan(
      title: "Conference Talk",
      parts: [
        part("Opening Story", notes: "Set stakes and audience context", seconds: 120, accent: .indigo),
        part("The Problem", notes: "Why existing approaches break", seconds: 180, accent: .coral),
        part("Architecture Deep Dive", notes: "Walk through the core diagram", seconds: 360, accent: .teal),
        part("Live Demo", notes: "Verify invariants in real time", seconds: 300, accent: .amber),
        part("Lessons & Wrap-Up", notes: "Three concrete takeaways", seconds: 120, accent: .mint),
        part("Q&A Buffer", notes: "Repeat audience questions", seconds: 120, accent: .plum),
      ],
      targetSlotSeconds: 1200,
      pacingMode: .fixed,
      tolerance: 30
    )
  }

  /// 45-minute Academic Seminar.
  public static func academicSeminar() -> TalkPlan {
    plan(
      title: "Academic Seminar",
      parts: [
        part("Motivation", notes: "Research gap and headline claim", seconds: 300, accent: .indigo),
        part("Related Work", notes: "Position against prior systems", seconds: 480, accent: .plum),
        part("Formal Model", notes: "Key definitions and theorems", seconds: 720, accent: .teal),
        part("Evaluation", notes: "Benchmarks and limitations", seconds: 600, accent: .amber),
        part("Discussion & Questions", notes: "Open floor", seconds: 600, accent: .mint),
      ],
      targetSlotSeconds: 2700,
      pacingMode: .rollover,
      tolerance: 60
    )
  }

  /// Default library seeded on first launch.
  public static func starterLibrary() -> [TalkPlan] {
    [lightningTalk(), conferenceTalk(), academicSeminar()]
  }
}
