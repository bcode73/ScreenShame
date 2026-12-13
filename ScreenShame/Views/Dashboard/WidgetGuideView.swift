import SwiftUI

/// Visual 3-step instructions for adding Lock Screen and Home Screen widgets.
struct WidgetGuideView: View {
    let isPremium: Bool

    enum Surface: String, CaseIterable, Identifiable {
        case lock = "LOCK SCREEN"
        case home = "HOME SCREEN"
        var id: String { rawValue }
    }

    @State private var surface: Surface = .lock

    private var steps: [(icon: String, title: String, detail: String)] {
        switch surface {
        case .lock:
            [
                ("hand.tap.fill", "Long-press the Lock Screen", "Unlock with Face ID, then press and hold anywhere on the Lock Screen."),
                ("slider.horizontal.3", "Tap “Customize” → Lock Screen", "Tap the widget row under the clock, or the date above it for the inline widget."),
                ("plus.square.fill", "Add Doomroast", "Find Doomroast. Pick the wide “Roast” widget, or the round one: its ring fills up toward your limit. Tap Done."),
            ]
        case .home:
            [
                ("hand.tap.fill", "Long-press the Home Screen", "Press and hold an empty area until the apps jiggle."),
                ("plus.circle.fill", "Tap “Edit” → “Add Widget”", "Top-left corner. Search for “Doomroast”."),
                ("square.grid.2x2.fill", "Pick a size", "Small, Medium, or the Large “Shame Poster”. Tap “Add Widget” and drop it somewhere you can't avoid."),
            ]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel(text: "Widget setup")
            Text("Put the shame where you can't miss it.")
                .font(Theme.display(22))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 0) {
                ForEach(Surface.allCases) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { surface = item }
                    } label: {
                        Text(item.rawValue)
                            .font(Theme.mono(11, .heavy))
                            .foregroundStyle(surface == item ? Theme.black : Theme.dim)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(surface == item ? Theme.bone : .clear)
                            .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
                    }
                    .buttonStyle(.hapticPlain)
                }
            }

            VStack(spacing: 0) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 14) {
                        Text(String(format: "%02d", index + 1))
                            .font(Theme.mono(22, .heavy))
                            .foregroundStyle(Theme.alarm)
                            .frame(width: 36, alignment: .leading)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Image(systemName: step.icon)
                                    .foregroundStyle(Theme.bone)
                                Text(step.title)
                                    .font(Theme.mono(13, .heavy))
                                    .foregroundStyle(Theme.bone)
                            }
                            Text(step.detail)
                                .font(Theme.mono(11, .medium))
                                .foregroundStyle(Theme.dim)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 14)
                    if index < steps.count - 1 { Hairline() }
                }
            }

            Text("Widgets need a number. Turn on auto-tracking above so they update every 15 minutes. Medium and Large widgets have a shuffle button for a new roast.")
                .font(Theme.mono(10, .bold))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)

            if !isPremium {
                Text(surface == .lock
                     ? "FREE: Lock Screen widgets show a locked placeholder. Lifetime makes them live."
                     : "FREE: one small teaser widget with a “Doomroast” watermark. Lifetime shows your real number.")
                    .font(Theme.mono(10, .bold))
                    .foregroundStyle(Theme.alarm)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .brutalCard()
    }
}
