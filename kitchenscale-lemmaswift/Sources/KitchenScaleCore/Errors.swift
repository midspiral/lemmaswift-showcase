import Foundation

public enum KitchenScaleError: Error, Equatable, Hashable, Sendable {
    case zeroDenominator
    case arithmeticOverflow
    case nonPositiveQuantity
    case nonPositiveDensity
    case missingDensity
    case incompatibleUnits
    case nonPositiveServings
    case invalidRecipe
    case ingredientNotFound
    case historyCapacityExceeded
}

public enum BakersMathError: Error, Equatable, Hashable, Sendable {
    case emptyFlourBlend
    case nonPositiveFlourShare
    case flourBlendMustSumToOneHundredPercent
    case nonPositiveTargetHydration
    case negativeLevainPercentage
    case nonPositiveStarterHydration
    case negativeSaltPercentage
    case negativeEnrichmentPercentage
    case nonPositiveTargetWeight
    case impossibleNegativeAddedFlour
    case impossibleNegativeAddedWater
    case arithmeticOverflow
}

public enum TimelineError: Error, Equatable, Hashable, Sendable {
    case invalidOvenRackCapacity
    case duplicateStepID
    case nonPositiveDuration
    case nonPositiveOvenTemperature
    case unknownDependency
    case selfDependency
    case dependencyCycle
    case scheduleOverflow
    case unknownStep
    case nonPositiveDelay
    case cannotDelayCompletedStep
    case invalidScheduleState
    case delayConflictsWithActiveStep
}
