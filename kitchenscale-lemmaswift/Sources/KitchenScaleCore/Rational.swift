import Foundation

/// Exact rational number stored in canonical reduced form:
/// - `denominator > 0`
/// - `numerator >= -Rational.maxMagnitude` (excludes `Int.min` so negation never traps)
/// - `gcd(|numerator|, denominator) == 1` (so `0` is uniquely `0/1`)
///
/// Because canonical representation is unique, synthesized `Equatable` (`==`)
/// coincides exactly with mathematical rational equality.
public struct Rational: Equatable, Hashable, Codable, Sendable {
    public static let maxMagnitude: Int = 9_223_372_036_854_775_807
    public static let minSafe: Int = -9_223_372_036_854_775_807

    public let numerator: Int
    public let denominator: Int

    public init(uncheckedNumerator: Int, uncheckedDenominator: Int) {
        self.numerator = uncheckedNumerator
        self.denominator = uncheckedDenominator
    }

    //@ contract Returns the canonical non-negative rational zero (0/1).
    //@ verify
    //@ pure
    //@ opaque
    //@ ensures \result.isCanonical && \result.isNonNegative
    //@ ensures \result.numerator == 0 && \result.denominator == 1
    public static var zero: Rational {
        return Rational(uncheckedNumerator: 0, uncheckedDenominator: 1)
    }

    //@ contract Returns the canonical positive rational one (1/1).
    //@ verify
    //@ pure
    //@ opaque
    //@ ensures \result.isCanonical && \result.isPositive
    //@ ensures \result.numerator == 1 && \result.denominator == 1
    public static var one: Rational {
        return Rational(uncheckedNumerator: 1, uncheckedDenominator: 1)
    }

    //@ contract Positivity contract for gcd: given non-negative integers a and b (not both zero), returns a strictly positive integer.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires a >= 0 && b >= 0
    //@ requires a > 0 || b > 0
    //@ decreases b
    //@ ensures \result > 0
    public static func gcd(_ a: Int, _ b: Int) -> Int {
        if b == 0 {
            return a
        }
        return gcd(b, a % b)
    }

    //@ contract Returns the non-negative absolute value of x for x >= -Int.max (excluding Int.min).
    //@ verify
    //@ pure
    //@ requires x >= -9_223_372_036_854_775_807
    //@ ensures \result >= 0
    //@ ensures x >= 0 ==> \result == x
    //@ ensures x < 0 ==> \result == -x
    public static func absSafe(_ x: Int) -> Int {
        if x < 0 {
            return -x
        }
        return x
    }

    //@ contract Returns true if and only if denominator > 0, numerator >= -Int.max, and gcd(|numerator|, denominator) == 1.
    //@ verify
    //@ pure
    //@ ensures \result == (denominator > 0 && numerator >= -9_223_372_036_854_775_807 && Rational.gcd(Rational.absSafe(numerator), denominator) == 1)
    public var isCanonical: Bool {
        if denominator <= 0 {
            return false
        }
        if numerator < -9_223_372_036_854_775_807 {
            return false
        }
        return Rational.gcd(Rational.absSafe(numerator), denominator) == 1
    }

    //@ contract Returns true if and only if self is canonical and numerator > 0.
    //@ verify
    //@ pure
    //@ ensures \result == (isCanonical && numerator > 0)
    public var isPositive: Bool {
        return isCanonical && numerator > 0
    }

    //@ contract Returns true if and only if self is canonical and numerator >= 0.
    //@ verify
    //@ pure
    //@ ensures \result == (isCanonical && numerator >= 0)
    public var isNonNegative: Bool {
        return isCanonical && numerator >= 0
    }

    //@ contract Returns a + b when the sum lies in [-Int.max, Int.max], or nil if it overflows that range.
    //@ verify
    //@ pure
    //@ opaque
    //@ ensures switch \result { case .some(let v): v == a + b && v >= -9_223_372_036_854_775_807 && v <= 9_223_372_036_854_775_807; case .none: a + b < -9_223_372_036_854_775_807 || a + b > 9_223_372_036_854_775_807 }
    public static func checkedAdd(_ a: Int, _ b: Int) -> Int? {
        if a < -9_223_372_036_854_775_807 || b < -9_223_372_036_854_775_807 {
            if a < -9_223_372_036_854_775_807 && b > 0 {
                // a == Int.min and b > 0: a + b is in [-Int.max, -1]
                return a + b
            }
            if b < -9_223_372_036_854_775_807 && a > 0 {
                return a + b
            }
            return nil
        }
        if b > 0 {
            if a > 9_223_372_036_854_775_807 - b {
                return nil
            }
            return a + b
        } else {
            if a < -9_223_372_036_854_775_807 - b {
                return nil
            }
            return a + b
        }
    }

    //@ contract For non-negative a and b, returns a * b when it fits in 0...Int.max, or nil on overflow.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires a >= 0 && b >= 0
    //@ ensures switch \result { case .some(let v): v == a * b && v >= 0 && v <= 9_223_372_036_854_775_807; case .none: a * b > 9_223_372_036_854_775_807 }
    public static func checkedMulNonNeg(_ a: Int, _ b: Int) -> Int? {
        if a == 0 || b == 0 {
            return 0
        }
        let limit = 9_223_372_036_854_775_807 / b
        if a > limit {
            return nil
        }
        return a * b
    }

    //@ contract For a and b >= -Int.max, returns a * b when it lies in [-Int.max, Int.max], or nil on overflow.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires a >= -9_223_372_036_854_775_807 && b >= -9_223_372_036_854_775_807
    //@ ensures switch \result { case .some(let v): v == a * b && v >= -9_223_372_036_854_775_807 && v <= 9_223_372_036_854_775_807; case .none: a * b < -9_223_372_036_854_775_807 || a * b > 9_223_372_036_854_775_807 }
    public static func checkedMul(_ a: Int, _ b: Int) -> Int? {
        let absA = absSafe(a)
        let absB = absSafe(b)
        guard let mag = checkedMulNonNeg(absA, absB) else {
            return nil
        }
        let negative = (a < 0 && b > 0) || (a > 0 && b < 0)
        if negative {
            return -mag
        }
        return mag
    }

    //@ contract Constructs the canonical Rational equal to numerator/denominator when denominator != 0 and both inputs are >= -Int.max; throws zeroDenominator when denominator == 0 or arithmeticOverflow when either input is Int.min.
    //@ verify
    //@ ensures switch \result { case .success(let r): denominator != 0 && numerator >= -9_223_372_036_854_775_807 && denominator >= -9_223_372_036_854_775_807 && r.isCanonical && r.numerator * denominator == numerator * r.denominator; case .failure(let e): (denominator == 0 && e == .zeroDenominator) || (denominator != 0 && (numerator < -9_223_372_036_854_775_807 || denominator < -9_223_372_036_854_775_807) && e == .arithmeticOverflow) }
    public static func make(_ numerator: Int, _ denominator: Int) throws(KitchenScaleError) -> Rational {
        if denominator == 0 {
            throw .zeroDenominator
        }
        if numerator < -9_223_372_036_854_775_807 || denominator < -9_223_372_036_854_775_807 {
            throw .arithmeticOverflow
        }
        let signedNum = denominator < 0 ? -numerator : numerator
        let posDen = denominator < 0 ? -denominator : denominator
        if signedNum == 0 {
            return Rational(uncheckedNumerator: 0, uncheckedDenominator: 1)
        }
        let absNum = absSafe(signedNum)
        let g = gcd(absNum, posDen)
        let redAbs = absNum / g
        let redDen = posDen / g
        let redNum = signedNum < 0 ? -redAbs : redAbs
        return Rational(uncheckedNumerator: redNum, uncheckedDenominator: redDen)
    }

    //@ contract Constructs a strictly positive canonical Rational equal to numerator/denominator when both inputs are >= -Int.max and have the same non-zero sign; throws zeroDenominator when denominator == 0, arithmeticOverflow when either input is Int.min, or nonPositiveQuantity when the ratio is <= 0.
    //@ verify
    //@ ensures switch \result { case .success(let r): r.isPositive && denominator != 0 && numerator >= -9_223_372_036_854_775_807 && denominator >= -9_223_372_036_854_775_807 && r.numerator * denominator == numerator * r.denominator; case .failure(let e): (denominator == 0 && e == .zeroDenominator) || (denominator != 0 && (numerator < -9_223_372_036_854_775_807 || denominator < -9_223_372_036_854_775_807) && e == .arithmeticOverflow) || (denominator != 0 && numerator >= -9_223_372_036_854_775_807 && denominator >= -9_223_372_036_854_775_807 && ((numerator <= 0 && denominator > 0) || (numerator >= 0 && denominator < 0)) && e == .nonPositiveQuantity) }
    public static func makePositive(_ numerator: Int, _ denominator: Int) throws(KitchenScaleError) -> Rational {
        let r = try make(numerator, denominator)
        if r.numerator <= 0 {
            throw .nonPositiveQuantity
        }
        return r
    }

    //@ contract Constructs the canonical Rational value/1 for any value >= -Int.max, throwing arithmeticOverflow when value is Int.min.
    //@ verify
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator == value && r.denominator == 1; case .failure(let e): value < -9_223_372_036_854_775_807 && e == .arithmeticOverflow }
    public static func whole(_ value: Int) throws(KitchenScaleError) -> Rational {
        if value < -9_223_372_036_854_775_807 {
            throw .arithmeticOverflow
        }
        return Rational(uncheckedNumerator: value, uncheckedDenominator: 1)
    }

    //@ contract Returns the canonical negation (-numerator / denominator) of a canonical Rational.
    //@ verify
    //@ pure
    //@ requires isCanonical
    //@ ensures \result.isCanonical
    //@ ensures \result.numerator == -numerator && \result.denominator == denominator
    public func negated() -> Rational {
        return Rational(uncheckedNumerator: -numerator, uncheckedDenominator: denominator)
    }

    //@ contract Returns the canonical reciprocal of a non-zero canonical Rational, or throws zeroDenominator when numerator == 0.
    //@ verify
    //@ requires isCanonical
    //@ ensures switch \result { case .success(let r): numerator != 0 && r.isCanonical && r.numerator * numerator == r.denominator * denominator; case .failure(let e): numerator == 0 && e == .zeroDenominator }
    public func reciprocal() throws(KitchenScaleError) -> Rational {
        if numerator == 0 {
            throw .zeroDenominator
        }
        if numerator < 0 {
            return Rational(uncheckedNumerator: -denominator, uncheckedDenominator: -numerator)
        }
        return Rational(uncheckedNumerator: denominator, uncheckedDenominator: numerator)
    }

    //@ contract Adds two canonical Rationals into their exact canonical sum, throwing arithmeticOverflow if intermediate arithmetic overflows.
    //@ verify
    //@ requires isCanonical && other.isCanonical
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * other.denominator == (numerator * other.denominator + other.numerator * denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    public func adding(_ other: Rational) throws(KitchenScaleError) -> Rational {
        let g = Rational.gcd(denominator, other.denominator)
        let b1 = denominator / g
        let d1 = other.denominator / g
        guard let t1 = Rational.checkedMul(numerator, d1) else {
            throw .arithmeticOverflow
        }
        guard let t2 = Rational.checkedMul(other.numerator, b1) else {
            throw .arithmeticOverflow
        }
        guard let sumNum = Rational.checkedAdd(t1, t2) else {
            throw .arithmeticOverflow
        }
        guard let commonDen = Rational.checkedMulNonNeg(b1, other.denominator) else {
            throw .arithmeticOverflow
        }
        return try Rational.make(sumNum, commonDen)
    }

    //@ contract Subtracts canonical other from canonical self into their exact canonical difference, throwing arithmeticOverflow on overflow.
    //@ verify
    //@ requires isCanonical && other.isCanonical
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * other.denominator == (numerator * other.denominator - other.numerator * denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    public func subtracting(_ other: Rational) throws(KitchenScaleError) -> Rational {
        return try adding(other.negated())
    }

    //@ contract Multiplies two canonical Rationals into their exact canonical product, throwing arithmeticOverflow on overflow.
    //@ verify
    //@ requires isCanonical && other.isCanonical
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * other.denominator == numerator * other.numerator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    public func multiplying(_ other: Rational) throws(KitchenScaleError) -> Rational {
        if numerator == 0 || other.numerator == 0 {
            return Rational.zero
        }
        let absA = Rational.absSafe(numerator)
        let absC = Rational.absSafe(other.numerator)
        let g1 = Rational.gcd(absA, other.denominator)
        let g2 = Rational.gcd(absC, denominator)
        let a1Abs = absA / g1
        let d1 = other.denominator / g1
        let c1Abs = absC / g2
        let b1 = denominator / g2
        guard let magNum = Rational.checkedMulNonNeg(a1Abs, c1Abs) else {
            throw .arithmeticOverflow
        }
        guard let den = Rational.checkedMulNonNeg(b1, d1) else {
            throw .arithmeticOverflow
        }
        let negative = (numerator < 0 && other.numerator > 0) || (numerator > 0 && other.numerator < 0)
        let signedNum = negative ? -magNum : magNum
        return try Rational.make(signedNum, den)
    }

    //@ contract Divides canonical self by canonical other into their exact canonical quotient, throwing zeroDenominator when other is zero or arithmeticOverflow on overflow when other is non-zero.
    //@ verify
    //@ requires isCanonical && other.isCanonical
    //@ ensures switch \result { case .success(let r): other.numerator != 0 && r.isCanonical && r.numerator * denominator * other.numerator == numerator * other.denominator * r.denominator; case .failure(let e): (other.numerator == 0 && e == .zeroDenominator) || (other.numerator != 0 && e == .arithmeticOverflow) }
    public func dividing(by other: Rational) throws(KitchenScaleError) -> Rational {
        let inv = try other.reciprocal()
        return try multiplying(inv)
    }

    //@ contract Divides a canonical percentage value by 100 into its exact canonical fraction, throwing arithmeticOverflow on overflow.
    //@ verify
    //@ requires isCanonical
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * 100 == numerator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    public func asPercentageFraction() throws(KitchenScaleError) -> Rational {
        let hundred = try Rational.whole(100)
        return try dividing(by: hundred)
    }

    //@ contract Compares two positive fractions a/b and c/d without overflow, returning -1 if a/b < c/d, 0 if equal, and 1 if a/b > c/d.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires a > 0 && b > 0 && c > 0 && d > 0
    //@ decreases b + d
    //@ ensures \result == -1 || \result == 0 || \result == 1
    //@ ensures (\result == 0) <==> (a * d == c * b)
    //@ ensures (\result < 0) <==> (a * d < c * b)
    //@ ensures (\result > 0) <==> (a * d > c * b)
    public static func comparePositive(_ a: Int, _ b: Int, _ c: Int, _ d: Int) -> Int {
        let q1 = a / b
        let r1 = a % b
        let q2 = c / d
        let r2 = c % d
        if q1 < q2 {
            return -1
        }
        if q1 > q2 {
            return 1
        }
        if r1 == 0 && r2 == 0 {
            return 0
        }
        if r1 == 0 {
            return -1
        }
        if r2 == 0 {
            return 1
        }
        return comparePositive(d, r2, b, r1)
    }

    //@ contract Compares two canonical Rationals without overflow, returning -1 if self < other, 0 if equal, and 1 if self > other.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires isCanonical && other.isCanonical
    //@ ensures \result == -1 || \result == 0 || \result == 1
    //@ ensures (\result == 0) <==> (numerator * other.denominator == other.numerator * denominator)
    //@ ensures (\result < 0) <==> (numerator * other.denominator < other.numerator * denominator)
    //@ ensures (\result > 0) <==> (numerator * other.denominator > other.numerator * denominator)
    public func compare(to other: Rational) -> Int {
        if numerator == 0 {
            if other.numerator == 0 {
                return 0
            }
            return other.numerator > 0 ? -1 : 1
        }
        if other.numerator == 0 {
            return numerator > 0 ? 1 : -1
        }
        if numerator < 0 && other.numerator > 0 {
            return -1
        }
        if numerator > 0 && other.numerator < 0 {
            return 1
        }
        if numerator > 0 {
            return Rational.comparePositive(numerator, denominator, other.numerator, other.denominator)
        }
        // Both negative: a/b < c/d <==> |c|/d < |a|/b
        return Rational.comparePositive(Rational.absSafe(other.numerator), other.denominator, Rational.absSafe(numerator), denominator)
    }

    //@ contract Decomposes a non-negative canonical Rational into (whole, remainderNumerator, denominator) with whole >= 0, 0 <= remainderNumerator < denominator, same denominator, and whole * denominator + remainderNumerator == numerator.
    //@ verify
    //@ pure
    //@ requires isCanonical && numerator >= 0
    //@ ensures \result.whole >= 0 && \result.remainderNumerator >= 0 && \result.remainderNumerator < \result.denominator
    //@ ensures \result.denominator == denominator
    //@ ensures \result.whole * \result.denominator + \result.remainderNumerator == numerator
    public func mixedFractionParts() -> (whole: Int, remainderNumerator: Int, denominator: Int) {
        let wholePart = numerator / denominator
        let rem = numerator % denominator
        return (whole: wholePart, remainderNumerator: rem, denominator: denominator)
    }
}
