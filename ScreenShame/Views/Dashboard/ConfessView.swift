import SwiftUI
import WidgetKit

/// Lets the user enter today's real total from Settings › Screen Time.
/// Needed because the DeviceActivityReport extension is sandboxed: its numbers can be
/// displayed, but never read back by the app or widgets.
struct ConfessView: View {
    let persona: Persona

    @Environment(\.dismiss) private var dismiss
    @State private var hours: Int
    @State private var minutes: Int
    private let current: Int

    init(persona: Persona) {
        self.persona = persona
        let current = SharedStore.confessedMinutes()
        self.current = current
        // Start the wheels at today's number, so a small nudge is all it takes.
        let start = min(current > 0 ? current : SharedStore.minutes(), SharedStore.minutesElapsedToday())
        _hours = State(initialValue: start / 60)
        _minutes = State(initialValue: start % 60)
    }

    private var total: Int { hours * 60 + minutes }
    /// More than the time since midnight is a typo.
    private var isTooMuch: Bool { total > SharedStore.minutesElapsedToday() }

    var body: some View {
        ZStack {
            BrutalBackground()
            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: "Confession booth")
                Text("How bad was it really?")
                    .font(Theme.display(30))
                    .foregroundStyle(Theme.bone)
                Text("Copy today's total from the report on the dashboard, or from Settings › Screen Time.")
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 0) {
                    Picker("Hours", selection: $hours) {
                        ForEach(0..<24, id: \.self) { Text("\($0)h").tag($0) }
                    }
                    .pickerStyle(.wheel)
                    Picker("Minutes", selection: $minutes) {
                        ForEach(0..<60, id: \.self) { Text("\($0)m").tag($0) }
                    }
                    .pickerStyle(.wheel)
                }
                .font(Theme.mono(20, .heavy))
                .frame(height: 130)
                .onChange(of: total) { _, _ in Haptics.impact(.light) }

                if isTooMuch {
                    Text("It's only been \(ShameTime.format(SharedStore.minutesElapsedToday())) since midnight.")
                        .font(Theme.body(14, .medium))
                        .foregroundStyle(Theme.alarm)
                } else {
                    Text("“\(RoastEngine.roast(minutes: total, persona: persona))”")
                        .font(Theme.body(15, .semibold))
                        .foregroundStyle(Theme.bone)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button("Confess \(ShameTime.format(total))") {
                    save(total)
                }
                .buttonStyle(.brutal)
                .disabled(isTooMuch)
                .opacity(isTooMuch ? 0.4 : 1)

                if current > 0 {
                    Button("Clear my confession") {
                        save(0)
                    }
                    .buttonStyle(.brutalGhost)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(Theme.padding)
        }
    }

    private func save(_ minutes: Int) {
        SharedStore.setConfessedMinutes(minutes)
        WidgetCenter.shared.reloadAllTimelines()
        Haptics.success()
        dismiss()
    }
}
