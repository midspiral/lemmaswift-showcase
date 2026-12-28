import Foundation

/// Realistic culinary starter recipes, baker's formulas, and multi-dish meal plans
/// for first-launch offline use.
public enum StarterData {
    private static func r(_ n: Int, _ d: Int = 1) -> Rational {
        try! Rational.make(n, d)
    }

    private static func p(_ n: Int, _ d: Int = 1) -> Rational {
        try! Rational.makePositive(n, d)
    }

    public static func defaultRecipes() -> [Recipe] {
        let breadFlourDensity = p(127, 240)
        let apFlourDensity = p(120, 240)
        let wwFlourDensity = p(113, 240)
        let waterDensity = p(1, 1)
        let sugarDensity = p(200, 240)
        let brownSugarDensity = p(213, 240)
        let butterDensity = p(227, 240)
        let oliveOilDensity = p(216, 240)
        let saltDensity = p(288, 240)
        let chocChipDensity = p(170, 240)

        let sourdough = Recipe(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111101")!,
            title: "Sourdough Country Loaf",
            baseServings: p(1),
            notes: "75% true hydration boule with 80/20 bread and whole wheat flour. Bulk ferment 4 hours with 4 coil folds, then cold proof overnight at 38°F.",
            ingredients: [
                Ingredient(id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!, name: "Bread Flour", quantity: p(360), unit: .g, gramsPerMl: breadFlourDensity),
                Ingredient(id: UUID(uuidString: "11111111-1111-1111-1111-111111111112")!, name: "Whole Wheat Flour", quantity: p(90), unit: .g, gramsPerMl: wwFlourDensity),
                Ingredient(id: UUID(uuidString: "11111111-1111-1111-1111-111111111113")!, name: "Water (85°F)", quantity: p(325), unit: .g, gramsPerMl: waterDensity),
                Ingredient(id: UUID(uuidString: "11111111-1111-1111-1111-111111111114")!, name: "Active Levain (100% hyd.)", quantity: p(100), unit: .g, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "11111111-1111-1111-1111-111111111115")!, name: "Fine Sea Salt", quantity: p(10), unit: .g, gramsPerMl: saltDensity),
            ]
        )

        let neapolitanPizza = Recipe(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222201")!,
            title: "Neapolitan Pizza Dough",
            baseServings: p(4),
            notes: "Four 260g dough balls at 65% hydration. Cold ferment 48–72 hours for airy blistered cornicione.",
            ingredients: [
                Ingredient(id: UUID(uuidString: "22222222-2222-2222-2222-222222222211")!, name: "Tipo 00 / Bread Flour", quantity: p(600), unit: .g, gramsPerMl: breadFlourDensity),
                Ingredient(id: UUID(uuidString: "22222222-2222-2222-2222-222222222212")!, name: "Cold Water", quantity: p(390), unit: .ml, gramsPerMl: waterDensity),
                Ingredient(id: UUID(uuidString: "22222222-2222-2222-2222-222222222213")!, name: "Fine Sea Salt", quantity: p(18), unit: .g, gramsPerMl: saltDensity),
                Ingredient(id: UUID(uuidString: "22222222-2222-2222-2222-222222222214")!, name: "Instant Yeast", quantity: p(1, 2), unit: .tsp, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "22222222-2222-2222-2222-222222222215")!, name: "Extra-Virgin Olive Oil", quantity: p(1), unit: .tbsp, gramsPerMl: oliveOilDensity),
            ]
        )

        let roastChicken = Recipe(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333301")!,
            title: "Roast Chicken Dinner",
            baseServings: p(4),
            notes: "Crisp-skinned 425°F roast chicken with herb Yukon Gold potatoes and garlic-butter jus.",
            ingredients: [
                Ingredient(id: UUID(uuidString: "33333333-3333-3333-3333-333333333311")!, name: "Whole Chicken", quantity: p(4), unit: .lb, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "33333333-3333-3333-3333-333333333312")!, name: "Yukon Gold Potatoes", quantity: p(2), unit: .lb, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "33333333-3333-3333-3333-333333333313")!, name: "Unsalted Butter", quantity: p(3), unit: .tbsp, gramsPerMl: butterDensity),
                Ingredient(id: UUID(uuidString: "33333333-3333-3333-3333-333333333314")!, name: "Olive Oil", quantity: p(2), unit: .tbsp, gramsPerMl: oliveOilDensity),
                Ingredient(id: UUID(uuidString: "33333333-3333-3333-3333-333333333315")!, name: "Garlic Cloves", quantity: p(6), unit: .each, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "33333333-3333-3333-3333-333333333316")!, name: "Lemon", quantity: p(1), unit: .each, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "33333333-3333-3333-3333-333333333317")!, name: "Kosher Salt", quantity: p(4), unit: .tsp, gramsPerMl: saltDensity),
            ]
        )

        let cookies = Recipe(
            id: UUID(uuidString: "44444444-4444-4444-4444-444444444401")!,
            title: "Classic Chocolate Chip Cookies",
            baseServings: p(24),
            notes: "Chewy centers, crisp edges. Tap any cup/tbsp measurement to convert cleanly to grams with exact FDA ratios.",
            ingredients: [
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444411")!, name: "All-Purpose Flour", quantity: p(9, 4), unit: .cup, gramsPerMl: apFlourDensity),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444412")!, name: "Unsalted Butter", quantity: p(1), unit: .cup, gramsPerMl: butterDensity),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444413")!, name: "Granulated Sugar", quantity: p(3, 4), unit: .cup, gramsPerMl: sugarDensity),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444414")!, name: "Packed Brown Sugar", quantity: p(3, 4), unit: .cup, gramsPerMl: brownSugarDensity),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444415")!, name: "Large Eggs", quantity: p(2), unit: .each, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444416")!, name: "Vanilla Extract", quantity: p(2), unit: .tsp, gramsPerMl: waterDensity),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444417")!, name: "Baking Soda", quantity: p(1), unit: .tsp, gramsPerMl: nil),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444418")!, name: "Fine Sea Salt", quantity: p(1, 2), unit: .tsp, gramsPerMl: saltDensity),
                Ingredient(id: UUID(uuidString: "44444444-4444-4444-4444-444444444419")!, name: "Semisweet Chocolate Chips", quantity: p(2), unit: .cup, gramsPerMl: chocChipDensity),
            ]
        )

        return [sourdough, neapolitanPizza, roastChicken, cookies]
    }

    public static func defaultBakersFormula() -> BakersFormula {
        BakersFormula(
            title: "Country Sourdough Boule",
            flourBlend: [
                FlourComponent(id: UUID(uuidString: "55555555-5555-5555-5555-555555555501")!, name: "Bread Flour", share: p(80, 100)),
                FlourComponent(id: UUID(uuidString: "55555555-5555-5555-5555-555555555502")!, name: "Whole Wheat Flour", share: p(20, 100)),
            ],
            targetHydration: p(75, 100),
            levainFraction: p(20, 100),
            starterHydration: p(100, 100),
            saltFraction: p(2, 100),
            enrichmentFraction: r(0, 1)
        )
    }

    public static func bakersPresets() -> [BakersFormula] {
        [
            defaultBakersFormula(),
            BakersFormula(
                title: "High-Hydration Ciabatta",
                flourBlend: [
                    FlourComponent(id: UUID(uuidString: "55555555-5555-5555-5555-555555555511")!, name: "High-Protein Bread Flour", share: p(100, 100)),
                ],
                targetHydration: p(82, 100),
                levainFraction: p(15, 100),
                starterHydration: p(100, 100),
                saltFraction: p(22, 1000),
                enrichmentFraction: p(3, 100)
            ),
            BakersFormula(
                title: "Stiff-Levain Panettone Base",
                flourBlend: [
                    FlourComponent(id: UUID(uuidString: "55555555-5555-5555-5555-555555555521")!, name: "Strong Bread Flour", share: p(90, 100)),
                    FlourComponent(id: UUID(uuidString: "55555555-5555-5555-5555-555555555522")!, name: "Whole Spelt", share: p(10, 100)),
                ],
                targetHydration: p(65, 100),
                levainFraction: p(25, 100),
                starterHydration: p(50, 100),
                saltFraction: p(18, 1000),
                enrichmentFraction: p(25, 100)
            ),
        ]
    }

    public static func defaultMealPlans() -> [MealPlan] {
        // Meal 1: Sunday Roast Chicken Dinner (425°F Chicken + 425°F Potatoes + 375°F Garlic Bread temp conflict!)
        let prepChicken = UUID(uuidString: "66666666-6666-6666-6666-666666666601")!
        let roastChicken = UUID(uuidString: "66666666-6666-6666-6666-666666666602")!
        let restChicken = UUID(uuidString: "66666666-6666-6666-6666-666666666603")!
        let prepPotatoes = UUID(uuidString: "66666666-6666-6666-6666-666666666604")!
        let roastPotatoes = UUID(uuidString: "66666666-6666-6666-6666-666666666605")!
        let prepBread = UUID(uuidString: "66666666-6666-6666-6666-666666666606")!
        let bakeBread = UUID(uuidString: "66666666-6666-6666-6666-666666666607")!
        let tossSalad = UUID(uuidString: "66666666-6666-6666-6666-666666666608")!

        let sundayRoast = MealPlan(
            id: UUID(uuidString: "66666666-6666-6666-6666-666666666600")!,
            title: "Sunday Roast Chicken Dinner",
            targetServeMinute: 19 * 60, // 7:00 PM
            ovenRackCapacity: 2,
            steps: [
                CookingStep(id: prepChicken, dishName: "Roast Chicken", title: "Pat dry, season & truss chicken", durationMinutes: 20, dependencies: [], resource: .none),
                CookingStep(id: roastChicken, dishName: "Roast Chicken", title: "Roast chicken at 425°F", durationMinutes: 70, dependencies: [prepChicken], resource: .oven(tempF: 425)),
                CookingStep(id: restChicken, dishName: "Roast Chicken", title: "Rest chicken & carve", durationMinutes: 15, dependencies: [roastChicken], resource: .none),
                CookingStep(id: prepPotatoes, dishName: "Herb Potatoes", title: "Quarter & toss Yukon Golds", durationMinutes: 15, dependencies: [], resource: .none),
                CookingStep(id: roastPotatoes, dishName: "Herb Potatoes", title: "Roast potatoes at 425°F", durationMinutes: 45, dependencies: [prepPotatoes], resource: .oven(tempF: 425)),
                CookingStep(id: prepBread, dishName: "Garlic Bread", title: "Slice baguette & spread garlic butter", durationMinutes: 10, dependencies: [], resource: .none),
                CookingStep(id: bakeBread, dishName: "Garlic Bread", title: "Bake garlic bread at 375°F", durationMinutes: 15, dependencies: [prepBread], resource: .oven(tempF: 375)),
                CookingStep(id: tossSalad, dishName: "Green Salad", title: "Whisk vinaigrette & toss greens", durationMinutes: 10, dependencies: [], resource: .none),
            ]
        )

        // Meal 2: Overnight Sourdough & Roasted Tomato Soup (previous-day cold proof + 1-rack oven conflict!)
        let autolyse = UUID(uuidString: "77777777-7777-7777-7777-777777777701")!
        let bulkFerment = UUID(uuidString: "77777777-7777-7777-7777-777777777702")!
        let shapeDough = UUID(uuidString: "77777777-7777-7777-7777-777777777703")!
        let coldProof = UUID(uuidString: "77777777-7777-7777-7777-777777777704")!
        let bakeLoaf = UUID(uuidString: "77777777-7777-7777-7777-777777777705")!
        let coolLoaf = UUID(uuidString: "77777777-7777-7777-7777-777777777706")!
        let prepSoup = UUID(uuidString: "77777777-7777-7777-7777-777777777707")!
        let roastTomatoes = UUID(uuidString: "77777777-7777-7777-7777-777777777708")!
        let blendSoup = UUID(uuidString: "77777777-7777-7777-7777-777777777709")!

        let sourdoughSupper = MealPlan(
            id: UUID(uuidString: "77777777-7777-7777-7777-777777777700")!,
            title: "Overnight Sourdough & Tomato Soup",
            targetServeMinute: 18 * 60 + 30, // 6:30 PM
            ovenRackCapacity: 1,
            steps: [
                CookingStep(id: autolyse, dishName: "Sourdough Loaf", title: "Mix flour, water & levain", durationMinutes: 30, dependencies: [], resource: .none),
                CookingStep(id: bulkFerment, dishName: "Sourdough Loaf", title: "Bulk ferment + coil folds", durationMinutes: 240, dependencies: [autolyse], resource: .none),
                CookingStep(id: shapeDough, dishName: "Sourdough Loaf", title: "Preshape & basket shape", durationMinutes: 15, dependencies: [bulkFerment], resource: .none),
                CookingStep(id: coldProof, dishName: "Sourdough Loaf", title: "Overnight cold proof (fridge)", durationMinutes: 840, dependencies: [shapeDough], resource: .none),
                CookingStep(id: bakeLoaf, dishName: "Sourdough Loaf", title: "Bake Dutch oven boule at 450°F", durationMinutes: 45, dependencies: [coldProof], resource: .oven(tempF: 450)),
                CookingStep(id: coolLoaf, dishName: "Sourdough Loaf", title: "Cool loaf on wire rack", durationMinutes: 60, dependencies: [bakeLoaf], resource: .none),
                CookingStep(id: prepSoup, dishName: "Tomato Soup", title: "Halve Roma tomatoes & garlic", durationMinutes: 15, dependencies: [], resource: .none),
                CookingStep(id: roastTomatoes, dishName: "Tomato Soup", title: "Roast tomatoes at 400°F", durationMinutes: 40, dependencies: [prepSoup], resource: .oven(tempF: 400)),
                CookingStep(id: blendSoup, dishName: "Tomato Soup", title: "Simmer with basil & blend smooth", durationMinutes: 25, dependencies: [roastTomatoes], resource: .none),
            ]
        )

        return [sundayRoast, sourdoughSupper]
    }
}
