import Foundation

// Unverified presentation, parsing, and localized error glue.
// All numeric decomposition (`Rational.mixedFractionParts`, `TimelineScheduler.decomposeMinute`)
// and validated construction (`Rational.make`, `Rational.makePositive`) delegate to verified core functions.

public struct IngredientDensityPreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let gramsPerMl: Rational
    public let gramsPerCupLabel: String

    public init(id: String, name: String, gramsPerMl: Rational, gramsPerCupLabel: String) {
        self.id = id
        self.name = name
        self.gramsPerMl = gramsPerMl
        self.gramsPerCupLabel = gramsPerCupLabel
    }

    public static let allPresets: [IngredientDensityPreset] = [
        IngredientDensityPreset(id: "water", name: "Water", gramsPerMl: try! Rational.makePositive(1, 1), gramsPerCupLabel: "240 g/cup"),
        IngredientDensityPreset(id: "ap_flour", name: "All-Purpose Flour", gramsPerMl: try! Rational.makePositive(120, 240), gramsPerCupLabel: "120 g/cup"),
        IngredientDensityPreset(id: "bread_flour", name: "Bread Flour", gramsPerMl: try! Rational.makePositive(127, 240), gramsPerCupLabel: "127 g/cup"),
        IngredientDensityPreset(id: "ww_flour", name: "Whole Wheat Flour", gramsPerMl: try! Rational.makePositive(113, 240), gramsPerCupLabel: "113 g/cup"),
        IngredientDensityPreset(id: "sugar", name: "Granulated Sugar", gramsPerMl: try! Rational.makePositive(200, 240), gramsPerCupLabel: "200 g/cup"),
        IngredientDensityPreset(id: "brown_sugar", name: "Packed Brown Sugar", gramsPerMl: try! Rational.makePositive(213, 240), gramsPerCupLabel: "213 g/cup"),
        IngredientDensityPreset(id: "butter", name: "Unsalted Butter", gramsPerMl: try! Rational.makePositive(227, 240), gramsPerCupLabel: "227 g/cup"),
        IngredientDensityPreset(id: "honey", name: "Honey", gramsPerMl: try! Rational.makePositive(340, 240), gramsPerCupLabel: "340 g/cup"),
        IngredientDensityPreset(id: "olive_oil", name: "Olive Oil", gramsPerMl: try! Rational.makePositive(216, 240), gramsPerCupLabel: "216 g/cup"),
        IngredientDensityPreset(id: "milk", name: "Whole Milk", gramsPerMl: try! Rational.makePositive(245, 240), gramsPerCupLabel: "245 g/cup"),
        IngredientDensityPreset(id: "salt", name: "Fine Sea Salt", gramsPerMl: try! Rational.makePositive(288, 240), gramsPerCupLabel: "288 g/cup"),
        IngredientDensityPreset(id: "choc_chips", name: "Chocolate Chips", gramsPerMl: try! Rational.makePositive(170, 240), gramsPerCupLabel: "170 g/cup"),
    ]
}

public extension CulinaryUnit {
    var symbol: String {
        switch self {
        case .tsp: return "tsp"
        case .tbsp: return "tbsp"
        case .flOz: return "fl oz"
        case .cup: return "cup"
        case .ml: return "ml"
        case .liter: return "L"
        case .g: return "g"
        case .kg: return "kg"
        case .oz: return "oz"
        case .lb: return "lb"
        case .each: return "each"
        }
    }

    var displayName: String {
        switch self {
        case .tsp: return "Teaspoon (tsp)"
        case .tbsp: return "Tablespoon (tbsp)"
        case .flOz: return "Fluid Ounce (fl oz)"
        case .cup: return "Cup"
        case .ml: return "Milliliter (ml)"
        case .liter: return "Liter (L)"
        case .g: return "Gram (g)"
        case .kg: return "Kilogram (kg)"
        case .oz: return "Ounce (oz)"
        case .lb: return "Pound (lb)"
        case .each: return "Each / Count"
        }
    }

    var prefersMixedFractionDisplay: Bool {
        switch self {
        case .tsp, .tbsp, .flOz, .cup, .each:
            return true
        case .ml, .liter, .g, .kg, .oz, .lb:
            return false
        }
    }
}

public extension Rational {
    /// Approximate Double value strictly for SwiftUI charts/sliders (never used for domain math).
    var approximateDouble: Double {
        guard denominator != 0 else { return 0 }
        return Double(numerator) / Double(denominator)
    }

    /// Formats as an exact mixed fraction (e.g. `1 1/3`, `3/4`, `2`) when denominator is culinary-friendly,
    /// or clean decimal otherwise.
    func formattedMixedFraction() -> String {
        guard isCanonical else { return "\(numerator)/\(denominator)" }
        let sign = numerator < 0 ? "-" : ""
        let mag = Rational(uncheckedNumerator: Rational.absSafe(numerator), uncheckedDenominator: denominator)
        let parts = mag.mixedFractionParts()
        if parts.remainderNumerator == 0 {
            return "\(sign)\(parts.whole)"
        }
        if parts.denominator <= 32 {
            if parts.whole == 0 {
                return "\(sign)\(parts.remainderNumerator)/\(parts.denominator)"
            }
            return "\(sign)\(parts.whole) \(parts.remainderNumerator)/\(parts.denominator)"
        }
        return formattedDecimal(maxFractionDigits: 2)
    }

    /// Formats cleanly as a whole number or trimmed decimal (e.g. `180`, `12.5`, `1.25`).
    func formattedDecimal(maxFractionDigits: Int = 1) -> String {
        guard denominator > 0 else { return "0" }
        if numerator % denominator == 0 {
            return "\(numerator / denominator)"
        }
        let value = approximateDouble
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = maxFractionDigits
        formatter.usesGroupingSeparator = false
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.\(maxFractionDigits)f", value)
    }

    /// Formats a quantity paired with its `CulinaryUnit` using culinary conventions.
    func formatted(for unit: CulinaryUnit) -> String {
        let numberText: String
        if unit.prefersMixedFractionDisplay {
            numberText = formattedMixedFraction()
        } else {
            let digits = (unit == .kg || unit == .liter || unit == .lb) ? 2 : 1
            numberText = formattedDecimal(maxFractionDigits: digits)
        }
        if unit == .each {
            return numberText
        }
        return "\(numberText) \(unit.symbol)"
    }

    /// Formats a fraction (e.g. `3/4`) as a percentage string (`75%`, `2.5%`).
    func formattedAsPercent() -> String {
        if let hundred = try? Rational.whole(100),
           let pct = try? multiplying(hundred) {
            return "\(pct.formattedDecimal(maxFractionDigits: 1))%"
        }
        return "\(String(format: "%.1f", approximateDouble * 100.0))%"
    }

    /// Parses user input like `"1 1/3"`, `"3/4"`, `"12.5"`, `"180"`, or `"0"` into a canonical `Rational`.
    static func parse(_ raw: String, allowZero: Bool = false) throws(KitchenScaleError) -> Rational {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw .nonPositiveQuantity }

        // Mixed fraction: "W N/D"
        let spaceParts = trimmed.split(whereSeparator: { $0.isWhitespace })
        if spaceParts.count == 2,
           let wholeVal = Int(spaceParts[0]),
           spaceParts[1].contains("/") {
            let fracParts = spaceParts[1].split(separator: "/")
            guard fracParts.count == 2,
                  let n = Int(fracParts[0]),
                  let d = Int(fracParts[1]),
                  wholeVal >= 0, n >= 0, d > 0 else {
                throw .nonPositiveQuantity
            }
            let wholeRat = try Rational.whole(wholeVal)
            let fracRat = try Rational.make(n, d)
            let combined = try wholeRat.adding(fracRat)
            if !allowZero && !combined.isPositive { throw .nonPositiveQuantity }
            return combined
        }

        // Simple fraction: "N/D"
        if trimmed.contains("/") {
            let fracParts = trimmed.split(separator: "/")
            guard fracParts.count == 2,
                  let n = Int(fracParts[0].trimmingCharacters(in: .whitespaces)),
                  let d = Int(fracParts[1].trimmingCharacters(in: .whitespaces)) else {
                throw .nonPositiveQuantity
            }
            let r = try Rational.make(n, d)
            if !allowZero && !r.isPositive { throw .nonPositiveQuantity }
            if allowZero && !r.isNonNegative { throw .nonPositiveQuantity }
            return r
        }

        // Decimal: "12.5"
        if trimmed.contains(".") {
            let decParts = trimmed.split(separator: ".", omittingEmptySubsequences: false)
            guard decParts.count == 2 else { throw .nonPositiveQuantity }
            let intStr = decParts[0].isEmpty ? "0" : String(decParts[0])
            let fracStr = String(decParts[1])
            guard !fracStr.isEmpty, fracStr.count <= 6,
                  let intPart = Int(intStr),
                  let fracPart = Int(fracStr),
                  intPart >= 0, fracPart >= 0 else {
                throw .nonPositiveQuantity
            }
            var scale = 1
            for _ in 0..<fracStr.count { scale *= 10 }
            let wholeRat = try Rational.whole(intPart)
            let fracRat = try Rational.make(fracPart, scale)
            let combined = try wholeRat.adding(fracRat)
            if !allowZero && !combined.isPositive { throw .nonPositiveQuantity }
            return combined
        }

        // Integer
        guard let intVal = Int(trimmed) else { throw .nonPositiveQuantity }
        let r = try Rational.whole(intVal)
        if !allowZero && !r.isPositive { throw .nonPositiveQuantity }
        if allowZero && !r.isNonNegative { throw .nonPositiveQuantity }
        return r
    }
}

public extension TimelineScheduler {
    static func formatMinute(_ minute: Int) -> String {
        let clamped = max(-2_000_000_000, min(2_000_000_000, minute))
        let parts = decomposeMinute(clamped)
        let isPM = parts.hour24 >= 12
        let hour12 = parts.hour24 % 12 == 0 ? 12 : parts.hour24 % 12
        let minStr = parts.minuteOfHour < 10 ? "0\(parts.minuteOfHour)" : "\(parts.minuteOfHour)"
        let meridiem = isPM ? "PM" : "AM"
        let clock = "\(hour12):\(minStr) \(meridiem)"
        if parts.dayOffset < 0 {
            return "\(parts.dayOffset)d \(clock)"
        } else if parts.dayOffset > 0 {
            return "+\(parts.dayOffset)d \(clock)"
        }
        return clock
    }

    static func formatDuration(_ minutes: Int) -> String {
        if minutes < 60 {
            return "\(minutes)m"
        }
        let h = minutes / 60
        let m = minutes % 60
        if m == 0 {
            return "\(h)h"
        }
        return "\(h)h \(m)m"
    }
}

extension KitchenScaleError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .zeroDenominator: return "Denominator cannot be zero."
        case .arithmeticOverflow: return "Quantity exceeds safe 64-bit exact range."
        case .nonPositiveQuantity: return "Quantity must be greater than zero."
        case .nonPositiveDensity: return "Ingredient density must be greater than zero."
        case .missingDensity: return "Converting between volume and weight requires an ingredient density (g/ml)."
        case .incompatibleUnits: return "Count ('each') units cannot be converted to volume or weight."
        case .nonPositiveServings: return "Target servings must be greater than zero."
        case .invalidRecipe: return "Recipe contains invalid servings or ingredient quantities."
        case .ingredientNotFound: return "Selected ingredient was not found in the recipe."
        case .historyCapacityExceeded: return "Undo history limit reached."
        }
    }
}

extension BakersMathError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyFlourBlend: return "Add at least one flour to the blend."
        case .nonPositiveFlourShare: return "Every flour share must be greater than 0%."
        case .flourBlendMustSumToOneHundredPercent: return "Flour blend percentages must sum to exactly 100%."
        case .nonPositiveTargetHydration: return "Target hydration must be greater than 0%."
        case .negativeLevainPercentage: return "Levain percentage cannot be negative."
        case .nonPositiveStarterHydration: return "Starter hydration must be greater than 0% when using levain."
        case .negativeSaltPercentage: return "Salt percentage cannot be negative."
        case .negativeEnrichmentPercentage: return "Enrichment percentage cannot be negative."
        case .nonPositiveTargetWeight: return "Target weight must be greater than 0 g."
        case .impossibleNegativeAddedFlour: return "Impossible formula: levain contributes more flour than total flour."
        case .impossibleNegativeAddedWater: return "Impossible formula: levain contributes more water than target hydration allows (negative added water)."
        case .arithmeticOverflow: return "Formula calculation exceeded safe 64-bit exact range."
        }
    }
}

extension TimelineError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidOvenRackCapacity: return "Oven rack capacity must be at least 1."
        case .duplicateStepID: return "Meal plan contains duplicate step IDs."
        case .nonPositiveDuration: return "Every cooking step must take at least 1 minute."
        case .nonPositiveOvenTemperature: return "Oven temperature must be greater than 0°F."
        case .unknownDependency: return "A step references an unknown dependency."
        case .selfDependency: return "A step cannot depend on itself."
        case .dependencyCycle: return "Dependency cycle detected — steps cannot depend on each other in a loop."
        case .scheduleOverflow: return "Schedule times exceed safe integer horizon."
        case .unknownStep: return "Selected step was not found in the schedule."
        case .nonPositiveDelay: return "Delay must be greater than 0 minutes."
        case .cannotDelayCompletedStep: return "Completed steps cannot be delayed."
        case .invalidScheduleState: return "Schedule state is inconsistent."
        case .delayConflictsWithActiveStep: return "Extending this step conflicts with an already-started or completed step."
        }
    }
}
