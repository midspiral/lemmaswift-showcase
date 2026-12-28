import KitchenScaleCore
import SwiftUI

struct TimelineTabView: View {
    @Bindable var store: AppStore
    @State private var showingNewPlanSheet = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.mealPlans) { plan in
                    NavigationLink(value: plan.id) {
                        MealPlanRowView(plan: plan, liveSchedule: store.liveSchedules[plan.id])
                    }
                }
                .onDelete { offsets in
                    store.deleteMealPlans(at: offsets)
                }
            }
            .navigationTitle("Dinner Timeline")
            .navigationDestination(for: UUID.self) { planID in
                MealPlanDetailView(store: store, planID: planID)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewPlanSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New Meal Plan")
                }
            }
            .sheet(isPresented: $showingNewPlanSheet) {
                MealPlanEditorSheet(existing: nil) { created in
                    store.upsertMealPlan(created)
                }
            }
        }
    }
}

private struct MealPlanRowView: View {
    let plan: MealPlan
    let liveSchedule: CookingSchedule?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(plan.title)
                    .font(.headline)
                Spacer()
                Text("Serve \(TimelineScheduler.formatMinute(liveSchedule?.projectedServeMinute ?? plan.targetServeMinute))")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.orange.opacity(0.14), in: Capsule())
                    .foregroundStyle(.orange)
            }
            HStack(spacing: 12) {
                Label("\(plan.steps.count) steps", systemImage: "list.bullet")
                Label("\(plan.ovenRackCapacity) oven \(plan.ovenRackCapacity == 1 ? "rack" : "racks")", systemImage: "oven")
                if liveSchedule != nil {
                    Text("Live")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.green.opacity(0.2), in: Capsule())
                        .foregroundStyle(.green)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct MealPlanDetailView: View {
    @Bindable var store: AppStore
    let planID: UUID

    @State private var liveCookMode = false
    @State private var showingAddStepSheet = false
    @State private var editingStep: CookingStep?
    @State private var showingEditPlanSheet = false
    @State private var delayAlertMessage: String?

    private var plan: MealPlan? {
        store.mealPlan(id: planID)
    }

    var body: some View {
        Group {
            if let plan {
                let scheduleResult = store.currentSchedule(for: plan)
                List {
                    // MARK: Target Serve Time & Oven Settings
                    Section("Target & Oven") {
                        DatePicker(
                            "Dinner Ready At",
                            selection: Binding(
                                get: { minuteToDate(plan.targetServeMinute) },
                                set: { newDate in
                                    let updated = MealPlan(
                                        id: plan.id,
                                        title: plan.title,
                                        targetServeMinute: dateToMinute(newDate),
                                        ovenRackCapacity: plan.ovenRackCapacity,
                                        steps: plan.steps
                                    )
                                    store.upsertMealPlan(updated)
                                }
                            ),
                            displayedComponents: .hourAndMinute
                        )

                        Stepper(
                            "Oven Rack Capacity: \(plan.ovenRackCapacity)",
                            value: Binding(
                                get: { plan.ovenRackCapacity },
                                set: { newCap in
                                    let updated = MealPlan(
                                        id: plan.id,
                                        title: plan.title,
                                        targetServeMinute: plan.targetServeMinute,
                                        ovenRackCapacity: newCap,
                                        steps: plan.steps
                                    )
                                    store.upsertMealPlan(updated)
                                }
                            ),
                            in: 1...4
                        )

                        Toggle("Live Cook Mode (+Delay Ripple)", isOn: $liveCookMode)
                            .tint(.orange)
                    }

                    switch scheduleResult {
                    case .failure(let error):
                        Section("Schedule Error") {
                            Label(error.localizedDescription, systemImage: "exclamationmark.octagon.fill")
                                .foregroundStyle(.red)
                                .font(.callout.weight(.medium))
                        }

                    case .success(let schedule):
                        let slippedMinutes = schedule.projectedServeMinute - schedule.targetServeMinute
                        let completedCount = schedule.entries.filter { $0.status == .completed }.count

                        Section("Projected Serving Time") {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(TimelineScheduler.formatMinute(schedule.projectedServeMinute))
                                        .font(.title2.weight(.bold))
                                        .foregroundStyle(slippedMinutes > 0 ? .red : .primary)
                                    if slippedMinutes > 0 {
                                        Text("+\(slippedMinutes) min behind \(TimelineScheduler.formatMinute(schedule.targetServeMinute)) target")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.red)
                                    } else {
                                        Text("On schedule · \(completedCount)/\(schedule.entries.count) steps done")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if store.liveSchedules[plan.id] != nil {
                                    Button("Reset") {
                                        store.resetLiveSchedule(planID: plan.id)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                        }

                        Section("Chronological Schedule") {
                            let stepTitleByID = Dictionary(uniqueKeysWithValues: schedule.entries.map { ($0.id, $0.step.title) })
                            ForEach(schedule.entries) { entry in
                                ScheduleEntryCard(
                                    entry: entry,
                                    stepTitleByID: stepTitleByID,
                                    liveCookMode: liveCookMode,
                                    onSetStatus: { newStatus in
                                        do {
                                            try store.setStepStatus(plan: plan, stepID: entry.id, status: newStatus)
                                        } catch {
                                            delayAlertMessage = error.localizedDescription
                                        }
                                    },
                                    onDelay: { minutes in
                                        do {
                                            try store.delayStep(plan: plan, stepID: entry.id, extraMinutes: minutes)
                                        } catch {
                                            delayAlertMessage = error.localizedDescription
                                        }
                                    },
                                    onEdit: {
                                        editingStep = entry.step
                                    }
                                )
                            }
                        }
                    }

                    // MARK: Plan Steps Management
                    Section("Manage Steps") {
                        ForEach(plan.steps) { step in
                            Button {
                                editingStep = step
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(dishColor(for: step.dishName))
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(step.title)
                                            .foregroundStyle(.primary)
                                        Text("\(step.dishName) · \(TimelineScheduler.formatDuration(step.durationMinutes))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if case .oven(let tempF) = step.resource {
                                        Text("\(tempF)°F")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.red)
                                    }
                                }
                            }
                        }
                        .onDelete { offsets in
                            var remaining = plan.steps
                            let removedIDs = Set(offsets.map { remaining[$0].id })
                            for idx in offsets.sorted(by: >) {
                                remaining.remove(at: idx)
                            }
                            let cleanedSteps = remaining.map { step in
                                CookingStep(
                                    id: step.id,
                                    dishName: step.dishName,
                                    title: step.title,
                                    durationMinutes: step.durationMinutes,
                                    dependencies: step.dependencies.filter { !removedIDs.contains($0) },
                                    resource: step.resource
                                )
                            }
                            let updated = MealPlan(
                                id: plan.id,
                                title: plan.title,
                                targetServeMinute: plan.targetServeMinute,
                                ovenRackCapacity: plan.ovenRackCapacity,
                                steps: cleanedSteps
                            )
                            store.upsertMealPlan(updated)
                        }

                        Button {
                            showingAddStepSheet = true
                        } label: {
                            Label("Add Cooking Step", systemImage: "plus.circle")
                        }
                    }
                }
                .navigationTitle(plan.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Edit") {
                            showingEditPlanSheet = true
                        }
                    }
                }
                .sheet(isPresented: $showingAddStepSheet) {
                    StepEditorSheet(existing: nil, allSteps: plan.steps) { newStep in
                        let updated = MealPlan(
                            id: plan.id,
                            title: plan.title,
                            targetServeMinute: plan.targetServeMinute,
                            ovenRackCapacity: plan.ovenRackCapacity,
                            steps: plan.steps + [newStep]
                        )
                        store.upsertMealPlan(updated)
                    }
                }
                .sheet(item: $editingStep) { step in
                    StepEditorSheet(existing: step, allSteps: plan.steps) { edited in
                        let updated = MealPlan(
                            id: plan.id,
                            title: plan.title,
                            targetServeMinute: plan.targetServeMinute,
                            ovenRackCapacity: plan.ovenRackCapacity,
                            steps: plan.steps.map { $0.id == edited.id ? edited : $0 }
                        )
                        store.upsertMealPlan(updated)
                    }
                }
                .sheet(isPresented: $showingEditPlanSheet) {
                    MealPlanEditorSheet(existing: plan) { edited in
                        store.upsertMealPlan(edited)
                    }
                }
                .alert("Timeline Update", isPresented: Binding(
                    get: { delayAlertMessage != nil },
                    set: { if !$0 { delayAlertMessage = nil } }
                )) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(delayAlertMessage ?? "")
                }
            } else {
                ContentUnavailableView("Meal Plan Not Found", systemImage: "calendar.badge.exclamationmark")
            }
        }
    }

    private func minuteToDate(_ minute: Int) -> Date {
        let cal = Calendar.current
        let clamped = max(0, min(1439, ((minute % 1440) + 1440) % 1440))
        let h = clamped / 60
        let m = clamped % 60
        return cal.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }

    private func dateToMinute(_ date: Date) -> Int {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (comps.hour ?? 19) * 60 + (comps.minute ?? 0)
    }
}

private struct ScheduleEntryCard: View {
    let entry: ScheduledStep
    let stepTitleByID: [UUID: String]
    let liveCookMode: Bool
    let onSetStatus: (StepStatus) -> Void
    let onDelay: (Int) -> Void
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(entry.step.dishName)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(dishColor(for: entry.step.dishName).opacity(0.18), in: Capsule())
                            .foregroundStyle(dishColor(for: entry.step.dishName))

                        if entry.startMinute < 0 {
                            Label("Previous Day", systemImage: "moon.stars.fill")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.indigo.opacity(0.16), in: Capsule())
                                .foregroundStyle(.indigo)
                        }

                        if case .oven(let tempF) = entry.step.resource {
                            Label("\(tempF)°F Oven", systemImage: "flame.fill")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.red.opacity(0.15), in: Capsule())
                                .foregroundStyle(.red)
                        }
                    }

                    Text(entry.step.title)
                        .font(.body.weight(.semibold))
                        .strikethrough(entry.status == .completed)
                        .foregroundStyle(entry.status == .completed ? .secondary : .primary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(TimelineScheduler.formatMinute(entry.startMinute))
                        .font(.subheadline.monospacedDigit().weight(.bold))
                    Text("→ \(TimelineScheduler.formatMinute(entry.endMinute))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Text(TimelineScheduler.formatDuration(entry.step.durationMinutes))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if !entry.step.dependencies.isEmpty {
                let depNames = entry.step.dependencies.compactMap { stepTitleByID[$0] }
                if !depNames.isEmpty {
                    Text("After: \(depNames.joined(separator: ", "))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if liveCookMode {
                HStack(spacing: 8) {
                    Picker("Status", selection: Binding(
                        get: { entry.status },
                        set: { onSetStatus($0) }
                    )) {
                        Text("Pending").tag(StepStatus.pending)
                        Text("Active").tag(StepStatus.inProgress)
                        Text("Done").tag(StepStatus.completed)
                    }
                    .pickerStyle(.segmented)

                    if entry.status != .completed {
                        Button("+5m") { onDelay(5) }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .tint(.orange)

                        Button("+10m") { onDelay(10) }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .tint(.orange)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            if !liveCookMode {
                onEdit()
            }
        }
    }
}

private struct MealPlanEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let existing: MealPlan?
    let onSave: (MealPlan) -> Void

    @State private var title: String
    @State private var rackCapacity: Int
    @State private var error: String?

    init(existing: MealPlan?, onSave: @escaping (MealPlan) -> Void) {
        self.existing = existing
        self.onSave = onSave
        _title = State(initialValue: existing?.title ?? "")
        _rackCapacity = State(initialValue: existing?.ovenRackCapacity ?? 2)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Meal Plan") {
                    TextField("Title (e.g. Thanksgiving Dinner)", text: $title)
                    Stepper("Oven Rack Capacity: \(rackCapacity)", value: $rackCapacity, in: 1...4)
                }
                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
            }
            .navigationTitle(existing == nil ? "New Meal Plan" : "Edit Meal Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !clean.isEmpty else {
                            error = "Please enter a title."
                            return
                        }
                        let plan = MealPlan(
                            id: existing?.id ?? UUID(),
                            title: clean,
                            targetServeMinute: existing?.targetServeMinute ?? (19 * 60),
                            ovenRackCapacity: rackCapacity,
                            steps: existing?.steps ?? []
                        )
                        onSave(plan)
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct StepEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let existing: CookingStep?
    let allSteps: [CookingStep]
    let onSave: (CookingStep) -> Void

    @State private var dishName: String
    @State private var title: String
    @State private var durationMinutes: Int
    @State private var usesOven: Bool
    @State private var ovenTempF: Int
    @State private var selectedDeps: Set<UUID>
    @State private var error: String?

    init(existing: CookingStep?, allSteps: [CookingStep], onSave: @escaping (CookingStep) -> Void) {
        self.existing = existing
        self.allSteps = allSteps
        self.onSave = onSave
        _dishName = State(initialValue: existing?.dishName ?? "")
        _title = State(initialValue: existing?.title ?? "")
        _durationMinutes = State(initialValue: existing?.durationMinutes ?? 20)
        if case .oven(let t) = existing?.resource {
            _usesOven = State(initialValue: true)
            _ovenTempF = State(initialValue: t)
        } else {
            _usesOven = State(initialValue: false)
            _ovenTempF = State(initialValue: 400)
        }
        _selectedDeps = State(initialValue: Set(existing?.dependencies ?? []))
    }

    private var candidateDependencies: [CookingStep] {
        allSteps.filter { $0.id != existing?.id }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Step Details") {
                    TextField("Dish (e.g. Roast Chicken)", text: $dishName)
                    TextField("Step Title", text: $title)
                    Stepper("Duration: \(durationMinutes) min", value: $durationMinutes, in: 1...1440, step: 5)
                }

                Section("Resource") {
                    Toggle("Uses Shared Oven", isOn: $usesOven)
                    if usesOven {
                        Stepper("Temperature: \(ovenTempF)°F", value: $ovenTempF, in: 150...550, step: 25)
                    }
                }

                if !candidateDependencies.isEmpty {
                    Section("Depends On (Must Finish First)") {
                        ForEach(candidateDependencies) { cand in
                            Button {
                                if selectedDeps.contains(cand.id) {
                                    selectedDeps.remove(cand.id)
                                } else {
                                    selectedDeps.insert(cand.id)
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(cand.title).foregroundStyle(.primary)
                                        Text(cand.dishName).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if selectedDeps.contains(cand.id) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.orange)
                                    }
                                }
                            }
                        }
                    }
                }

                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
            }
            .navigationTitle(existing == nil ? "Add Step" : "Edit Step")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cleanDish = dishName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanDish.isEmpty, !cleanTitle.isEmpty else {
                            error = "Please enter both a dish name and step title."
                            return
                        }
                        let step = CookingStep(
                            id: existing?.id ?? UUID(),
                            dishName: cleanDish,
                            title: cleanTitle,
                            durationMinutes: durationMinutes,
                            dependencies: Array(selectedDeps),
                            resource: usesOven ? .oven(tempF: ovenTempF) : .none
                        )
                        onSave(step)
                        dismiss()
                    }
                }
            }
        }
    }
}

private func dishColor(for dishName: String) -> Color {
    let palette: [Color] = [.orange, .teal, .indigo, .pink, .green, .brown, .purple]
    var hash = 0
    for scalar in dishName.unicodeScalars {
        hash = (hash &* 31) &+ Int(scalar.value)
    }
    let idx = abs(hash) % palette.count
    return palette[idx]
}
