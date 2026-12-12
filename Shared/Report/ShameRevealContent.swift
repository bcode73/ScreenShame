import SwiftUI

// Compiled into: ScreenShame (app), ScreenShameReport.

/// The onboarding "reveal" layout: today's number, the persona's roast, the worst app,
/// and a yearly projection. Rendered by the report extension with real data, or by
/// the app with `DemoData` in Preview Mode.
struct ShameRevealContent: View {
    let minutes: Int
    let persona: Persona
    let topAppName: String?
    let topAppMinutes: Int
    let pickups: Int

    @State private var appeared = false

    private var tier: UsageTier { UsageTier(minutes: minutes) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("TODAY YOU GAVE YOUR PHONE")
                .font(Theme.mono(11, .heavy))
                .tracking(2)
                .foregroundStyle(Theme.dim)

            Text(ShameTime.format(minutes))
                .font(Theme.display(76))
                .foregroundStyle(Theme.alarm)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .monospacedDigit()
                .scaleEffect(appeared ? 1 : 0.6, anchor: .leading)
                .opacity(appeared ? 1 : 0)

            HStack(spacing: 4) {
                ForEach(UsageTier.allCases, id: \.rawValue) { level in
                    Rectangle()
                        .fill(level <= tier ? Theme.alarm : Theme.border)
                        .frame(height: 6)
                }
            }
            Text("STATUS: \(tier.label)")
                .font(Theme.mono(11, .heavy))
                .foregroundStyle(Theme.alarm)

            VStack(alignment: .leading, spacing: 8) {
                Text("\(persona.emoji) \(persona.displayName.uppercased()) SAYS:")
                    .font(Theme.mono(10, .heavy))
                    .foregroundStyle(Theme.dim)
                Text("“\(RoastEngine.roast(minutes: minutes, persona: persona))”")
                    .font(Theme.display(22))
                    .foregroundStyle(Theme.bone)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(Rectangle().strokeBorder(Theme.alarm, lineWidth: Theme.hairline))
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 12)

            VStack(alignment: .leading, spacing: 6) {
                if let topAppName, topAppMinutes > 0 {
                    fact("WORST OFFENDER", "\(topAppName.uppercased()) · \(ShameTime.format(topAppMinutes))")
                }
                if pickups > 0 {
                    fact("PICKUPS", "\(pickups)×")
                }
                fact("AT THIS RATE", "\(ShameTime.daysPerYear(minutesPerDay: minutes)) DAYS A YEAR")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.black)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.15)) { appeared = true }
        }
    }

    private func fact(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(Theme.mono(11, .bold))
                .foregroundStyle(Theme.dim)
            Spacer()
            Text(value)
                .font(Theme.mono(12, .heavy))
                .foregroundStyle(Theme.bone)
                .lineLimit(1)
        }
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.border).frame(height: 1) }
    }
}
