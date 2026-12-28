import Foundation

/// Curated starter decisions demonstrating mixed pros & cons across all 5 importance tiers.
public enum DecisionPresets {
  public static func defaultLibrary() -> [DecisionRecord] {
    let now = Date()
    return [
      DecisionRecord(
        decision: careerMove(),
        createdAt: now.addingTimeInterval(-3600 * 5),
        updatedAt: now.addingTimeInterval(-1200)
      ),
      DecisionRecord(
        decision: apartmentChoice(),
        createdAt: now.addingTimeInterval(-86_400 * 2),
        updatedAt: now.addingTimeInterval(-7200)
      ),
    ]
  }

  public static func careerMove() -> Decision {
    Decision(
      id: UUID(uuidString: "11111111-2222-3333-4444-555555555501") ?? UUID(),
      title: "Next Engineering Role",
      question: "Which offer gives the better next 3 years of growth and life balance?",
      optionA: DecisionOption(
        name: "Seed Startup",
        subtitle: "Staff Engineer • Equity heavy",
        factors: [
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555101") ?? UUID(),
            text: "Full architecture ownership from day one",
            notes: "Greenfield iOS + backend sync design",
            kind: .pro,
            importance: .high
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555102") ?? UUID(),
            text: "18-month runway if Series A slips",
            notes: "Requires comfort with startup volatility",
            kind: .con,
            importance: .medium
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555103") ?? UUID(),
            text: "Fully remote with async-first culture",
            kind: .pro,
            importance: .must
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555104") ?? UUID(),
            text: "Lower base salary (-15%)",
            kind: .con,
            importance: .high
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555105") ?? UUID(),
            text: "Founders I already trust and enjoy",
            kind: .pro,
            importance: .medium
          ),
        ]
      ),
      optionB: DecisionOption(
        name: "Big Tech Co",
        subtitle: "Senior Engineer • Liquid RSUs",
        factors: [
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555201") ?? UUID(),
            text: "Strong liquid compensation & 401k match",
            kind: .pro,
            importance: .high
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555202") ?? UUID(),
            text: "4 days/week in-office with 55 min commute",
            notes: "Nearly 8 hours/week lost in traffic",
            kind: .con,
            importance: .high
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555203") ?? UUID(),
            text: "Clear mentorship & mature tooling",
            kind: .pro,
            importance: .medium
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555204") ?? UUID(),
            text: "Slow quarterly planning cycles",
            kind: .con,
            importance: .low
          ),
          DecisionFactor(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555205") ?? UUID(),
            text: "Flexible remote team exception approved",
            notes: "Try toggling this between Must / High / removing it!",
            kind: .pro,
            importance: .must
          ),
        ]
      )
    )
  }

  public static func apartmentChoice() -> Decision {
    Decision(
      id: UUID(uuidString: "22222222-2222-3333-4444-555555555502") ?? UUID(),
      title: "Where to Live Next Year",
      question: "Renew in the city or move closer to trails and quiet space?",
      optionA: DecisionOption(
        name: "Downtown Loft",
        subtitle: "Walkable • 1BR + alcove",
        factors: [
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555101") ?? UUID(),
            text: "10-minute walk to coffee shops and transit",
            kind: .pro,
            importance: .high
          ),
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555102") ?? UUID(),
            text: "Street noise late on weekends",
            kind: .con,
            importance: .medium
          ),
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555103") ?? UUID(),
            text: "No dedicated home-office door",
            kind: .con,
            importance: .low
          ),
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555104") ?? UUID(),
            text: "No moving costs or broker fee",
            kind: .pro,
            importance: .medium
          ),
        ]
      ),
      optionB: DecisionOption(
        name: "Parkside 2BR",
        subtitle: "Quiet street • Dedicated office",
        factors: [
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555201") ?? UUID(),
            text: "Quiet second bedroom for focused work",
            kind: .pro,
            importance: .high
          ),
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555202") ?? UUID(),
            text: "No pets allowed in lease",
            notes: "Blocks adopting a dog next spring",
            kind: .con,
            importance: .dealBreaker
          ),
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555203") ?? UUID(),
            text: "South-facing balcony & morning sunlight",
            kind: .pro,
            importance: .medium
          ),
          DecisionFactor(
            id: UUID(uuidString: "22222222-2222-3333-4444-555555555204") ?? UUID(),
            text: "$220/mo cheaper rent",
            kind: .pro,
            importance: .high
          ),
        ]
      )
    )
  }

  public static func blankDecision(
    title: String = "New Decision",
    question: String = "",
    optionAName: String = "Option A",
    optionBName: String = "Option B"
  ) -> Decision {
    Decision(
      id: UUID(),
      title: title,
      question: question,
      optionA: DecisionOption(name: optionAName),
      optionB: DecisionOption(name: optionBName)
    )
  }
}
