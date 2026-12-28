import KitchenScaleCore
import SwiftUI

struct BakersMathTabView: View {
    @Bindable var store: AppStore
    var onExportedToRecipes: () -> Void

    @State private var showingExportConfirmation = false
    @State private var exportedTitle = ""

    private var solutionResult: Result<SolvedBakersFormula, BakersMathError> {
        store.solveCurrentBakersFormula()
    }

    private var flourSumPercent: Int {
        var sum = Rational.zero
        for comp in store.bakersFormula.flourBlend {
            if let next = try? sum.adding(comp.share) {
                sum = next
            }
        }
        return Int((sum.approximateDouble * 100.0).rounded())
    }

    private var flourBlendSumsToExactOne: Bool {
        var sum = Rational.zero
        for comp in store.bakersFormula.flourBlend {
            guard comp.share.isPositive, let next = try? sum.adding(comp.share) else {
                return false
            }
            sum = next
        }
        return !store.bakersFormula.flourBlend.isEmpty && sum == Rational.one
    }

    private func updateFormula(
        title: String? = nil,
        flourBlend: [FlourComponent]? = nil,
        targetHydration: Rational? = nil,
        levainFraction: Rational? = nil,
        starterHydration: Rational? = nil,
        saltFraction: Rational? = nil,
        enrichmentFraction: Rational? = nil
    ) {
        let cur = store.bakersFormula
        store.bakersFormula = BakersFormula(
            title: title ?? cur.title,
            flourBlend: flourBlend ?? cur.flourBlend,
            targetHydration: targetHydration ?? cur.targetHydration,
            levainFraction: levainFraction ?? cur.levainFraction,
            starterHydration: starterHydration ?? cur.starterHydration,
            saltFraction: saltFraction ?? cur.saltFraction,
            enrichmentFraction: enrichmentFraction ?? cur.enrichmentFraction
        )
        store.persist()
    }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: Presets & Title
                Section("Formula & Mode") {
                    TextField("Formula Name", text: Binding(
                        get: { store.bakersFormula.title },
                        set: { updateFormula(title: $0) }
                    ))

                    Picker("Solve Mode", selection: Binding(
                        get: { store.bakersSolveMode },
                        set: {
                            store.bakersSolveMode = $0
                            store.persist()
                        }
                    )) {
                        ForEach(BakersSolveMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text(store.bakersSolveMode == .totalFlour ? "Total Flour (g)" : "Target Dough Weight (g)")
                        Spacer()
                        TextField("Grams", text: Binding(
                            get: { store.bakersTargetGramsText },
                            set: {
                                store.bakersTargetGramsText = $0
                                store.persist()
                            }
                        ))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 110)
                    }
                }

                // MARK: Flour Blend Editor
                Section {
                    ForEach(Array(store.bakersFormula.flourBlend.enumerated()), id: \.element.id) { idx, comp in
                        FlourComponentRow(
                            component: comp,
                            onChangeName: { newName in
                                var blend = store.bakersFormula.flourBlend
                                guard idx < blend.count else { return }
                                blend[idx] = FlourComponent(id: blend[idx].id, name: newName, share: blend[idx].share)
                                updateFormula(flourBlend: blend)
                            },
                            onChangePercent: { pct in
                                if let rat = try? Rational.make(pct, 100) {
                                    var blend = store.bakersFormula.flourBlend
                                    guard idx < blend.count else { return }
                                    blend[idx] = FlourComponent(id: blend[idx].id, name: blend[idx].name, share: rat)
                                    updateFormula(flourBlend: blend)
                                }
                            }
                        )
                    }
                    .onDelete { offsets in
                        var blend = store.bakersFormula.flourBlend
                        for idx in offsets.sorted(by: >) where idx < blend.count {
                            blend.remove(at: idx)
                        }
                        updateFormula(flourBlend: blend)
                    }

                    Button {
                        let remaining = max(5, 100 - flourSumPercent)
                        let share = (try? Rational.makePositive(remaining, 100)) ?? (try! Rational.makePositive(10, 100))
                        var blend = store.bakersFormula.flourBlend
                        blend.append(FlourComponent(id: UUID(), name: "Rye Flour", share: share))
                        updateFormula(flourBlend: blend)
                    } label: {
                        Label("Add Flour to Blend", systemImage: "plus.circle")
                    }
                } header: {
                    HStack {
                        Text("Flour Blend")
                        Spacer()
                        Label(
                            flourBlendSumsToExactOne ? "100% Exact" : "\(flourSumPercent)% (must equal 100%)",
                            systemImage: flourBlendSumsToExactOne ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(flourBlendSumsToExactOne ? .green : .red)
                    }
                }

                // MARK: Baker's Percentages
                Section("Baker's Percentages (% of Total Flour)") {
                    PercentSliderRow(
                        title: "Target True Hydration",
                        fraction: store.bakersFormula.targetHydration,
                        range: 30...110,
                        step: 1
                    ) { newRat in
                        updateFormula(targetHydration: newRat)
                    }

                    PercentSliderRow(
                        title: "Levain (Preferment)",
                        fraction: store.bakersFormula.levainFraction,
                        range: 0...100,
                        step: 1
                    ) { newRat in
                        updateFormula(levainFraction: newRat)
                    }

                    if store.bakersFormula.levainFraction.numerator > 0 {
                        PercentSliderRow(
                            title: "Starter Hydration",
                            fraction: store.bakersFormula.starterHydration,
                            range: 40...200,
                            step: 5
                        ) { newRat in
                            updateFormula(starterHydration: newRat)
                        }
                    }

                    PercentSliderRow(
                        title: "Salt",
                        fraction: store.bakersFormula.saltFraction,
                        range: 0...5,
                        step: 0.2
                    ) { newRat in
                        updateFormula(saltFraction: newRat)
                    }

                    PercentSliderRow(
                        title: "Enrichment (Fat / Sugar)",
                        fraction: store.bakersFormula.enrichmentFraction,
                        range: 0...50,
                        step: 1
                    ) { newRat in
                        updateFormula(enrichmentFraction: newRat)
                    }
                }

                // MARK: Exact Solved Output or Impossible Error
                switch solutionResult {
                case .failure(let error):
                    Section("Formula Error") {
                        Label(error.localizedDescription, systemImage: "exclamationmark.octagon.fill")
                            .foregroundStyle(.red)
                            .font(.callout.weight(.medium))
                    }

                case .success(let solved):
                    Section("Exact Dough Summary") {
                        LabeledContent("Total Dough Weight") {
                            Text("\(solved.totalDoughWeight.formattedDecimal(maxFractionDigits: 1)) g")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(.orange)
                        }
                        LabeledContent("Total Flour (Added + Levain)", value: "\(solved.totalFlour.formattedDecimal(maxFractionDigits: 1)) g")
                        LabeledContent("Total Water (Added + Levain)", value: "\(solved.totalWater.formattedDecimal(maxFractionDigits: 1)) g")
                        LabeledContent("Verified True Hydration", value: solved.formula.targetHydration.formattedAsPercent())
                    }

                    Section("Weighing Breakdown (What to Put in the Bowl)") {
                        ForEach(solved.addedFlours) { wf in
                            LabeledContent("\(wf.name) (\(wf.share.formattedAsPercent()))") {
                                Text("\(wf.grams.formattedDecimal(maxFractionDigits: 1)) g")
                                    .monospacedDigit()
                                    .fontWeight(.semibold)
                            }
                        }

                        LabeledContent("Added Water") {
                            Text("\(solved.addedWater.formattedDecimal(maxFractionDigits: 1)) g")
                                .monospacedDigit()
                                .fontWeight(.semibold)
                        }

                        if solved.levain.numerator > 0 {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Active Levain (\(solved.formula.starterHydration.formattedAsPercent()) hyd.)")
                                    Spacer()
                                    Text("\(solved.levain.formattedDecimal(maxFractionDigits: 1)) g")
                                        .monospacedDigit()
                                        .fontWeight(.semibold)
                                }
                                Text("Contributes \(solved.levainFlour.formattedDecimal(maxFractionDigits: 1)) g flour + \(solved.levainWater.formattedDecimal(maxFractionDigits: 1)) g water")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        LabeledContent("Fine Sea Salt") {
                            Text("\(solved.salt.formattedDecimal(maxFractionDigits: 1)) g")
                                .monospacedDigit()
                                .fontWeight(.semibold)
                        }

                        if solved.enrichment.numerator > 0 {
                            LabeledContent("Enrichment") {
                                Text("\(solved.enrichment.formattedDecimal(maxFractionDigits: 1)) g")
                                    .monospacedDigit()
                                    .fontWeight(.semibold)
                            }
                        }
                    }

                    Section {
                        Button {
                            let recipe = store.exportSolvedFormulaToRecipes(solved)
                            exportedTitle = recipe.title
                            showingExportConfirmation = true
                        } label: {
                            Label("Save to Recipes", systemImage: "square.and.arrow.down.on.square")
                                .frame(maxWidth: .infinity)
                                .font(.headline)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Baker's Math")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Presets") {
                        ForEach(StarterData.bakersPresets(), id: \.title) { preset in
                            Button(preset.title) {
                                store.bakersFormula = preset
                                store.persist()
                            }
                        }
                    }
                }
            }
            .alert("Saved to Recipes", isPresented: $showingExportConfirmation) {
                Button("View Recipes") {
                    onExportedToRecipes()
                }
                Button("Stay Here", role: .cancel) {}
            } message: {
                Text("\"\(exportedTitle)\" was added to your Recipe Library with exact gram weights.")
            }
        }
    }
}

private struct FlourComponentRow: View {
    let component: FlourComponent
    let onChangeName: (String) -> Void
    let onChangePercent: (Int) -> Void

    @State private var nameText: String
    @State private var pctInt: Int

    init(component: FlourComponent, onChangeName: @escaping (String) -> Void, onChangePercent: @escaping (Int) -> Void) {
        self.component = component
        self.onChangeName = onChangeName
        self.onChangePercent = onChangePercent
        _nameText = State(initialValue: component.name)
        _pctInt = State(initialValue: Int((component.share.approximateDouble * 100.0).rounded()))
    }

    var body: some View {
        HStack {
            TextField("Flour Name", text: $nameText)
                .onChange(of: nameText) { _, val in onChangeName(val) }
            Spacer()
            Stepper("\(pctInt)%", value: $pctInt, in: 1...100, step: 5)
                .labelsHidden()
            Text("\(pctInt)%")
                .monospacedDigit()
                .frame(width: 46, alignment: .trailing)
                .fontWeight(.semibold)
        }
        .onChange(of: pctInt) { _, val in onChangePercent(val) }
    }
}

private struct PercentSliderRow: View {
    let title: String
    let fraction: Rational
    let range: ClosedRange<Double>
    let step: Double
    let onChange: (Rational) -> Void

    var body: some View {
        let currentPct = fraction.approximateDouble * 100.0
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(fraction.formattedAsPercent())
                    .monospacedDigit()
                    .fontWeight(.semibold)
                    .foregroundStyle(.orange)
            }
            Slider(
                value: Binding(
                    get: { min(range.upperBound, max(range.lowerBound, currentPct)) },
                    set: { newPct in
                        let tenths = Int((newPct * 10.0).rounded())
                        if let rat = try? Rational.make(tenths, 1000) {
                            onChange(rat)
                        }
                    }
                ),
                in: range,
                step: step
            )
        }
        .padding(.vertical, 2)
    }
}
