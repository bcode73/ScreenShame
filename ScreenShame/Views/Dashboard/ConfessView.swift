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

    init(persona: Persona) {
        self.persona = persona
        let current = SharedStore.confessedMinutes()
        _hours = State(initialValue: current / 60)
        _minutes = State(initialValue: current % 60)
    }

    private var total: Int { hours * 60 + minutes }

    var body: some View {
        ZStack {
            BrutalBackground()
            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: "Confession booth", accent: true)
                Text("How bad was it really?")
                    .font(Theme.display(30))
                    .foregroundStyle(Theme.bone)
                Text("Copy today's total from the report above (or Settings › Screen Time).")
                    .font(Theme.mono(12, .medium))
                    .foregroundStyle(Theme.dim)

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

                Text("“\(RoastEngine.roast(minutes: total, persona: persona))”")
                    .font(Theme.mono(13, .semibold))
                    .foregroundStyle(Theme.bone)
                    .fixedSize(horizontal: false, vertical: true)

                Button("Confess \(ShameTime.format(total))") {
                    SharedStore.setConfessedMinutes(total)
                    WidgetCenter.shared.reloadAllTimelines()
                    Haptics.success()
                    dismiss()
                }
                .buttonStyle(.brutal)
            }
            .padding(Theme.padding)
        }
    }
}
