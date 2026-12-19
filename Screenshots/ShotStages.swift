import SwiftUI
import UIKit
import WidgetKit

/// Shows the screen for one shot, full screen.
struct ShotStage: View {
    let shot: Shot

    var body: some View {
        switch shot {
        case .reveal: RevealShot()
        case .shield: ShieldShot()
        case .home: HomeShot()
        case .dashboard: ContentView()
        case .lock: LockShot()
        case .personas: PersonaSheet(onRequireUpgrade: {})
        case .share: ShareShot()
        case .paywall: PaywallView(context: .sheet) {}
        }
    }
}

// MARK: - Reveal

/// The onboarding reveal as it looks with real Screen Time (the report extension draws the
/// same `ShameRevealContent`), after a 2h guess.
private struct RevealShot: View {
    var body: some View {
        ZStack {
            BrutalBackground()
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    ForEach(0..<6, id: \.self) { index in
                        Rectangle()
                            .fill(index <= 4 ? Theme.bone : Theme.border)
                            .frame(height: 3)
                    }
                }
                .padding(.horizontal, Theme.padding)
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 0) {
                    Text("The verdict is in.")
                        .font(Theme.display(36))
                        .foregroundStyle(Theme.bone)
                        .padding(.top, 24)
                        .padding(.bottom, 20)

                    ScrollView {
                        // Pickups stay under 40 so the roast is the one that names the app.
                        ShameRevealContent(
                            minutes: ShotData.minutes,
                            persona: ShotData.persona,
                            topAppName: ShotData.topApp,
                            topAppMinutes: ShotData.topAppMinutes,
                            pickups: 0,
                            guessMinutes: ShotData.guessMinutes
                        )
                    }
                    .scrollIndicators(.hidden)

                    Text("Screenshot this. Your group chat deserves to know.")
                        .font(Theme.body(13))
                        .foregroundStyle(Theme.dim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)

                    Button("Okay. I need help.") {}
                        .buttonStyle(.brutal)
                }
                .padding(.horizontal, Theme.padding)
                .padding(.bottom, Theme.padding)
            }
        }
    }
}

// MARK: - Block screen

/// The block screen (ShieldConfigurationExtension) on the first block of the day at TikTok:
/// the same icon, colors and lines, laid out like iOS lays out a shield. The line is
/// TikTok's first one ("ONE MORE VIDEO, HUH?"), picked directly so the shot doesn't change
/// with the date. Downloaded lines are ignored.
private struct ShieldShot: View {
    private let screen = ShieldLines.fill(
        ShieldLines.lines(for: .tiktok, stage: .first)[0],
        name: ShotData.topApp,
        count: 1
    )

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 64, weight: .heavy))
                .foregroundStyle(Theme.alarm)
                .padding(.bottom, 26)
            Text(screen.title)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Theme.alarm)
                .multilineTextAlignment(.center)
                .padding(.bottom, 14)
            Text(screen.subtitle)
                .font(.system(size: 18))
                .foregroundStyle(Theme.bone)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Spacer()
            Text(screen.button)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.bone)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(Theme.alarm, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.horizontal, 34)
        .padding(.bottom, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.black.ignoresSafeArea())
    }
}

// MARK: - Home Screen widgets

private struct HomeShot: View {
    var body: some View {
        ZStack {
            Wallpaper()
            VStack(spacing: 26) {
                Spacer()
                HomeWidget(family: .systemLarge, size: CGSize(width: 364, height: 382))
                HomeWidget(family: .systemMedium, size: CGSize(width: 364, height: 170))
                Spacer()
                Spacer()
            }
        }
    }
}

/// A Home Screen widget drawn outside WidgetKit, at the 6.9-inch iPhone's widget size.
private struct HomeWidget: View {
    let family: WidgetFamily
    let size: CGSize

    var body: some View {
        let entry = ShotData.entry
        HomeScreenWidgetView(entry: entry, familyOverride: family)
            .frame(width: size.width, height: size.height)
            .background(entry.isAlarm ? Theme.alarm : Theme.black)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
    }
}

// MARK: - Lock Screen

private struct LockShot: View {
    private let entry = ShotData.entry

    var body: some View {
        ZStack {
            Wallpaper()
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        Text(Date.now.formatted(.dateTime.weekday(.abbreviated).day()))
                        LockScreenWidgetView(entry: entry, familyOverride: .accessoryInline)
                    }
                    .font(.system(size: 19, weight: .semibold))
                    .padding(.top, 14)

                    Text("9:41")
                        .font(.system(size: 108, weight: .bold, design: .rounded))
                        .padding(.top, -6)

                    HStack(spacing: 12) {
                        LockScreenWidgetView(entry: entry, familyOverride: .accessoryRectangular)
                            .frame(width: 172, height: 76)
                        LockScreenWidgetView(entry: entry, familyOverride: .accessoryCircular)
                            .frame(width: 76, height: 76)
                    }
                    .padding(.top, 2)
                }
                // The Lock Screen draws widgets in white, without color.
                .saturation(0)

                Spacer()

                notification
                    .padding(.horizontal, 12)
                    .padding(.bottom, 26)

                HStack {
                    lockButton("flashlight.off.fill")
                    Spacer()
                    lockButton("camera.fill")
                }
                .padding(.horizontal, 46)
                .padding(.bottom, 8)
            }
            .foregroundStyle(.white)
            .tint(.white)
        }
        // The Lock Screen's big clock replaces the status bar time.
        .statusBarHidden()
    }

    /// The notification the blocker sends when the limit runs out.
    private var notification: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(uiImage: UIImage(named: "ShotIcon") ?? UIImage())
                .resizable()
                .frame(width: 38, height: 38)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(RoastEngine.shieldTitle(persona: ShotData.persona))
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                    Spacer()
                    Text("now")
                        .font(.system(size: 13))
                        .opacity(0.6)
                }
                Text(RoastEngine.limitHitNotice(persona: ShotData.persona, limitMinutes: 60))
                    .font(.system(size: 15))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func lockButton(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .semibold))
            .frame(width: 50, height: 50)
            .background(.ultraThinMaterial, in: Circle())
    }
}

// MARK: - Shame Card

private struct ShareShot: View {
    var body: some View {
        let roast = RoastEngine.roast(minutes: ShotData.minutes, persona: ShotData.persona)
        let scale: CGFloat = 1.05
        VStack(spacing: 22) {
            Spacer(minLength: 0)
            ShareCardView(minutes: ShotData.minutes, persona: ShotData.persona, roast: roast)
                .scaleEffect(scale)
                .frame(width: ShareCardView.size.width * scale, height: ShareCardView.size.height * scale)
                .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: 1))
            Button("Share to your story") {}
                .buttonStyle(.brutal)
                .padding(.horizontal, 34)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.black.ignoresSafeArea())
    }
}

// MARK: - Shared

/// Dark red wallpaper behind the widget shots.
private struct Wallpaper: View {
    var body: some View {
        ZStack {
            Theme.black
            RadialGradient(
                colors: [Theme.alarm.opacity(0.55), Theme.alarm.opacity(0.12), .clear],
                center: UnitPoint(x: 0.5, y: 0.95),
                startRadius: 10,
                endRadius: 720
            )
        }
        .ignoresSafeArea()
    }
}
