import Foundation

public enum UnitFamily: String, Equatable, Hashable, Codable, Sendable {
    case volume
    case weight
    case count
}

public enum CulinaryUnit: String, CaseIterable, Equatable, Hashable, Codable, Sendable {
    // Volume (base unit: ml)
    case tsp
    case tbsp
    case flOz
    case cup
    case ml
    case liter
    // Weight (base unit: g)
    case g
    case kg
    case oz
    case lb
    // Discrete count
    case each

    //@ verify
    //@ pure
    public var family: UnitFamily {
        switch self {
        case .tsp, .tbsp, .flOz, .cup, .ml, .liter:
            return .volume
        case .g, .kg, .oz, .lb:
            return .weight
        case .each:
            return .count
        }
    }

    /// Exact FDA culinary metric & US customary factor into the family's base unit
    /// (`ml` for volume, `g` for weight, `1` for count).
    //@ contract Returns a strictly positive canonical Rational conversion factor into this unit family's base unit.
    //@ verify
    //@ pure
    //@ opaque
    //@ ensures \result.isPositive
    public var baseFactor: Rational {
        switch self {
        case .ml:
            return Rational(uncheckedNumerator: 1, uncheckedDenominator: 1)
        case .tsp:
            return Rational(uncheckedNumerator: 5, uncheckedDenominator: 1)
        case .tbsp:
            return Rational(uncheckedNumerator: 15, uncheckedDenominator: 1)
        case .flOz:
            return Rational(uncheckedNumerator: 30, uncheckedDenominator: 1)
        case .cup:
            return Rational(uncheckedNumerator: 240, uncheckedDenominator: 1)
        case .liter:
            return Rational(uncheckedNumerator: 1000, uncheckedDenominator: 1)
        case .g:
            return Rational(uncheckedNumerator: 1, uncheckedDenominator: 1)
        case .kg:
            return Rational(uncheckedNumerator: 1000, uncheckedDenominator: 1)
        case .oz:
            return Rational(uncheckedNumerator: 567, uncheckedDenominator: 20)
        case .lb:
            return Rational(uncheckedNumerator: 2268, uncheckedDenominator: 5)
        case .each:
            return Rational(uncheckedNumerator: 1, uncheckedDenominator: 1)
        }
    }
}

public enum UnitConverter {
    /// Converts a positive rational quantity from `from` unit to `to` unit.
    /// Cross-family (`volume <-> weight`) conversion requires a positive `gramsPerMl` density.
    //@ contract Converts a positive Rational quantity from `from` to `to` (identity when from == to, exact baseFactor ratio within the same non-count family, and using positive gramsPerMl density for volume <-> weight), throwing nonPositiveQuantity, incompatibleUnits, missingDensity, nonPositiveDensity, or (for valid cross-unit inputs) arithmeticOverflow.
    //@ verify
    //@ ensures switch \result { case .success(let r): quantity.isPositive && r.isPositive && (from == to ==> r == quantity) && (from != to ==> from.family != .count && to.family != .count); case .failure: true }
    //@ ensures switch \result { case .success(let r): from.family == to.family && from != to ==> r.numerator * to.baseFactor.numerator * quantity.denominator * from.baseFactor.denominator == quantity.numerator * from.baseFactor.numerator * r.denominator * to.baseFactor.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let r): from.family == .volume && to.family == .weight ==> gramsPerMl != nil && gramsPerMl!.isPositive && r.numerator * to.baseFactor.numerator * quantity.denominator * from.baseFactor.denominator * gramsPerMl!.denominator == quantity.numerator * from.baseFactor.numerator * gramsPerMl!.numerator * r.denominator * to.baseFactor.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let r): from.family == .weight && to.family == .volume ==> gramsPerMl != nil && gramsPerMl!.isPositive && r.numerator * to.baseFactor.numerator * gramsPerMl!.numerator * quantity.denominator * from.baseFactor.denominator == quantity.numerator * from.baseFactor.numerator * r.denominator * to.baseFactor.denominator * gramsPerMl!.denominator; case .failure: true }
    //@ ensures switch \result { case .success: true; case .failure(let e): (!quantity.isPositive && e == .nonPositiveQuantity) || (quantity.isPositive && from != to && (from.family == .count || to.family == .count) && e == .incompatibleUnits) || (quantity.isPositive && from.family != to.family && from.family != .count && to.family != .count && gramsPerMl == nil && e == .missingDensity) || (quantity.isPositive && from.family != to.family && from.family != .count && to.family != .count && gramsPerMl != nil && !gramsPerMl!.isPositive && e == .nonPositiveDensity) || (quantity.isPositive && from != to && from.family != .count && to.family != .count && (from.family == to.family || (gramsPerMl != nil && gramsPerMl!.isPositive)) && e == .arithmeticOverflow) }
    public static func convert(
        _ quantity: Rational,
        from: CulinaryUnit,
        to: CulinaryUnit,
        gramsPerMl: Rational?
    ) throws(KitchenScaleError) -> Rational {
        if !quantity.isPositive {
            throw .nonPositiveQuantity
        }
        if from == to {
            return quantity
        }
        let fromFamily = from.family
        let toFamily = to.family
        if fromFamily == .count || toFamily == .count {
            throw .incompatibleUnits
        }
        if fromFamily == toFamily {
            let inBase = try quantity.multiplying(from.baseFactor)
            return try inBase.dividing(by: to.baseFactor)
        }
        guard let density = gramsPerMl else {
            throw .missingDensity
        }
        if !density.isPositive {
            throw .nonPositiveDensity
        }
        if fromFamily == .volume {
            // volume -> ml -> g -> target weight unit
            let ml = try quantity.multiplying(from.baseFactor)
            let grams = try ml.multiplying(density)
            return try grams.dividing(by: to.baseFactor)
        } else {
            // weight -> g -> ml -> target volume unit
            let grams = try quantity.multiplying(from.baseFactor)
            let ml = try grams.dividing(by: density)
            return try ml.dividing(by: to.baseFactor)
        }
    }
}
