import SwiftUI

// Compiled into: ScreenShame (app), ScreenShameReport.

/// The onboarding "reveal" layout: the big number, the persona's roast, the worst app,
/// and a yearly projection. Rendered by the report extension with real data, or by
/// the app with `DemoData` in Preview Mode.
struct ShameRevealContent: View {
    let minutes: Int
    let persona: Persona
    let topAppName: String?
    let topAppMinutes: Int
    let pickups: Int
    var topAppBundleID: String? = nil
    var topAppIsGame: Bool = false
    /// Longest single session, in minutes (0 = unknown).
    var longestMinutes: Int = 0
    var topSiteDomain: String? = nil
    var topSiteMinutes: Int = 0
    /// True when `minutes` is a daily average of earlier days.
    var isDailyAverage: Bool = false
    var daysAveraged: Int = 0
    /// Today's running total, shown under an average.
    var todayMinutes: Int = 0
    /// Preview Mode: the numbers are made up, so say so.
    var isSample: Bool = false
    /// What the user guessed in onboarding (0 = no guess).
    var guessMinutes: Int = 0

    @State private var appeared = false

    private var tier: UsageTier { UsageTier(minutes: minutes) }

    /// Names the worst app when there is one; otherwise the style's own roast.
    private var roast: String {
        AppRoast.headline(UsageFacts(
            totalMinutes: minutes,
            topAppName: topAppName,
            topAppBundleID: topAppBundleID,
            topAppMinutes: topAppMinutes,
            topAppIsGame: topAppIsGame,
            pickups: pickups,
            longestMinutes: longestMinutes,
            topSiteDomain: topSiteDomain,
            topSiteMinutes: topSiteMinutes,
            isDailyAverage: isDailyAverage
        ), persona: persona)
    }

    private var headline: String {
        if isDailyAverage {
            return daysAveraged == 1 ? "YESTERDAY YOU GAVE YOUR PHONE" : "ON AN AVERAGE DAY YOU GIVE YOUR PHONE"
        }
        return "TODAY YOU GAVE YOUR PHONE"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if isSample {
                Text("SAMPLE DATA · NOT YOURS")
                    .font(Theme.mono(10, .heavy))
                    .tracking(1)
                    .foregroundStyle(Theme.alarm)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .overlay(Rectangle().strokeBorder(Theme.alarm, lineWidth: Theme.hairline))
            }

            if minutes == 0 {
                nothingLogged
            } else {
                verdict
            }

            brandFooter
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.black)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.15)) { appeared = true }
        }
    }

    // MARK: Sections

    @ViewBuilder
    private var verdict: some View {
        Text(headline)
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
            .foregroundStyle(Theme.bone)

        if guessMinutes > 0 {
            guessVerdict
        }

        VStack(alignment: .leading, spacing: 8) {
            Text("\(persona.emoji) \(persona.displayName.uppercased()) SAYS:")
                .font(Theme.mono(10, .heavy))
                .foregroundStyle(Theme.dim)
            Text("“\(roast)”")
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
                fact(isDailyAverage ? "WORST OFFENDER, PER DAY" : "WORST OFFENDER",
                     "\(topAppName.uppercased()) · \(ShameTime.format(topAppMinutes))")
            }
            if pickups > 0 {
                fact(isDailyAverage ? "PICKUPS A DAY" : "PICKUPS", "\(pickups)×")
            }
            if isDailyAverage, todayMinutes > 0 {
                fact("TODAY SO FAR", ShameTime.format(todayMinutes))
            }
            fact("AT THIS RATE", "\(ShameTime.daysPerYear(minutesPerDay: minutes)) DAYS A YEAR")
        }
    }

    /// "You guessed 2h. Off by 4h 42m." The screenshot moment.
    private var guessVerdict: some View {
        let gap = minutes - guessMinutes
        return VStack(alignment: .leading, spacing: 4) {
            Text("YOU GUESSED \(ShameTime.format(guessMinutes).uppercased())")
                .font(Theme.mono(11, .heavy))
                .tracking(1)
                .foregroundStyle(Theme.dim)
            if gap >= 15 {
                Text("OFF BY \(ShameTime.format(gap).uppercased())")
                    .font(Theme.display(34))
                    .foregroundStyle(Theme.bone)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("Even your guess is in denial.")
                    .font(Theme.body(15, .semibold))
                    .foregroundStyle(Theme.dim)
            } else if gap <= -15 {
                Text("YOU OVERESTIMATED")
                    .font(Theme.display(30))
                    .foregroundStyle(Theme.bone)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("Rare. It's still \(ShameTime.format(minutes)) a day.")
                    .font(Theme.body(15, .semibold))
                    .foregroundStyle(Theme.dim)
            } else {
                Text("DEAD ON")
                    .font(Theme.display(34))
                    .foregroundStyle(Theme.bone)
                Text("You knew exactly how bad it was. And kept going.")
                    .font(Theme.body(15, .semibold))
                    .foregroundStyle(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.alarm.opacity(0.14))
        .overlay(Rectangle().strokeBorder(Theme.alarm, lineWidth: Theme.hairline))
        .opacity(appeared ? 1 : 0)
    }

    /// Screen Time has no history yet (just switched on, or a brand-new phone).
    private var nothingLogged: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NOTHING LOGGED YET")
                .font(Theme.display(40))
                .foregroundStyle(Theme.alarm)
                .fixedSize(horizontal: false, vertical: true)
            Text("Screen Time hasn't recorded anything on this phone yet. Keep it switched on in Settings and \(persona.callName) will have plenty to say by tonight.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Small credit line so a screenshot of this screen tells people where it came from.
    private var brandFooter: some View {
        HStack(spacing: 6) {
            Rectangle().fill(Theme.alarm).frame(width: 8, height: 8)
            Text("ROASTED BY DOOMROAST")
                .font(Theme.mono(10, .heavy))
                .tracking(1.5)
                .foregroundStyle(Theme.dim)
            Spacer()
            Text("HOW BAD IS YOURS?")
                .font(Theme.mono(9, .bold))
                .foregroundStyle(Theme.faint)
        }
        .padding(.top, 6)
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
