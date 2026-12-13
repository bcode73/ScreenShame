import SwiftUI
import WidgetKit

/// Compact 3-column grid of roast styles with a preview card for the highlighted one.
/// Tapping a tile always previews it; `onTap` decides whether it also becomes active.
struct PersonaPicker: View {
    /// The persona currently voicing the app.
    let active: Persona
    /// The persona shown in the preview card (can be a locked one).
    let highlighted: Persona
    let isPremium: Bool
    let onTap: (Persona) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(Persona.allCases) { persona in
                    PersonaTile(
                        persona: persona,
                        isActive: persona == active,
                        isHighlighted: persona == highlighted,
                        isPremium: isPremium
                    ) {
                        onTap(persona)
                    }
                }
            }
            PersonaPreviewCard(persona: highlighted, isLocked: !highlighted.isAvailable(isPremium: isPremium))
        }
    }
}

struct PersonaTile: View {
    let persona: Persona
    let isActive: Bool
    let isHighlighted: Bool
    let isPremium: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Text(persona.emoji)
                    .font(.system(size: 28))
                Text(persona.shortName)
                    .font(Theme.mono(10, .heavy))
                    .foregroundStyle(isActive ? Theme.bone : Theme.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                marker
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 4)
            .background(isActive ? Theme.alarm.opacity(0.14) : Theme.surface)
            .overlay(
                Rectangle().strokeBorder(
                    isActive ? Theme.alarm : (isHighlighted ? Theme.bone : Theme.border),
                    lineWidth: isActive || isHighlighted ? 2 : Theme.hairline
                )
            )
        }
        .buttonStyle(.hapticPlain)
        .accessibilityLabel(persona.displayName)
        .accessibilityValue(accessibilityState)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private var accessibilityState: String {
        if isActive { return "In use" }
        return persona.isAvailable(isPremium: isPremium) ? "Available" : "Locked"
    }

    @ViewBuilder
    private var marker: some View {
        if isActive {
            Text("IN USE")
                .font(Theme.mono(8, .heavy))
                .foregroundStyle(Theme.alarm)
        } else if isPremium {
            Text(" ").font(Theme.mono(8, .heavy))
        } else if persona.isFree {
            Text("FREE")
                .font(Theme.mono(8, .heavy))
                .foregroundStyle(Theme.dim)
        } else {
            HStack(spacing: 2) {
                Image(systemName: "lock.fill")
                Text("PRO")
            }
            .font(Theme.mono(8, .heavy))
            .foregroundStyle(Theme.alarm)
        }
    }
}

/// Shows what a persona sounds like: a sample roast and what it says on the block screen.
struct PersonaPreviewCard: View {
    let persona: Persona
    var isLocked: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Text(persona.emoji).font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text(persona.displayName.uppercased())
                        .font(Theme.mono(13, .heavy))
                        .foregroundStyle(Theme.bone)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(persona.tagline)
                        .font(Theme.mono(10, .bold))
                        .foregroundStyle(Theme.faint)
                        .textCase(.uppercase)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                if isLocked { LockBadge() }
            }

            Text("“\(persona.sampleRoast)”")
                .font(Theme.mono(14, .semibold))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("ON THE BLOCK SCREEN:")
                    .font(Theme.mono(9, .heavy))
                    .foregroundStyle(Theme.dim)
                Text(RoastEngine.shieldTitle(persona: persona))
                    .font(Theme.mono(11, .heavy))
                    .foregroundStyle(Theme.alarm)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .brutalCard(highlighted: !isLocked)
        .animation(.easeOut(duration: 0.15), value: persona)
    }
}

/// The persona picker wired to storage: used in Settings and the dashboard's quick switcher.
/// Locked personas can be previewed; using one asks for the upgrade.
struct PersonaSwitcher: View {
    let onRequireUpgrade: () -> Void

    @Environment(StoreManager.self) private var store
    @Environment(NotificationManager.self) private var notifications
    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue
    @State private var highlighted: Persona?

    private var active: Persona {
        let picked = Persona(rawValue: personaRaw) ?? .freeDefault
        return picked.isAvailable(isPremium: store.isPremium) ? picked : .freeDefault
    }

    private var shown: Persona { highlighted ?? active }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PersonaPicker(active: active, highlighted: shown, isPremium: store.isPremium) { persona in
                highlighted = persona
                guard persona.isAvailable(isPremium: store.isPremium), persona != active else { return }
                personaRaw = persona.rawValue
                WidgetCenter.shared.reloadAllTimelines()
                // Re-queue the nightly roasts in the new voice.
                Task { await notifications.refresh() }
            }

            if !shown.isAvailable(isPremium: store.isPremium) {
                Button("Unlock all \(Persona.allCases.count) roast styles", action: onRequireUpgrade)
                    .buttonStyle(.brutal)
            }
        }
    }
}
