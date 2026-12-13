import SwiftUI

// MARK: - Button style

/// The only button style in the app. Fires a heavy haptic on every press.
struct BrutalButtonStyle: ButtonStyle {
    enum Kind {
        case primary    // alarm-red block
        case secondary  // bone outline
        case ghost      // text only
    }

    var kind: Kind = .primary
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(kind == .ghost ? Theme.mono(13, .semibold) : Theme.mono(15, .heavy))
            .textCase(kind == .ghost ? nil : .uppercase)
            .tracking(kind == .ghost ? 0 : 1)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .padding(.vertical, kind == .ghost ? 10 : 18)
            .padding(.horizontal, 16)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(background(pressed: configuration.isPressed))
            .overlay(
                Rectangle()
                    .strokeBorder(borderColor, lineWidth: kind == .ghost ? 0 : Theme.hairline)
            )
            .offset(y: configuration.isPressed ? 2 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
            .contentShape(Rectangle())
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { Haptics.impact(kind == .primary ? .heavy : .rigid) }
            }
    }

    private var foreground: Color {
        switch kind {
        case .primary: Theme.black
        case .secondary: Theme.bone
        case .ghost: Theme.dim
        }
    }

    private var borderColor: Color {
        switch kind {
        case .primary: Theme.alarm
        case .secondary: Theme.bone
        case .ghost: .clear
        }
    }

    @ViewBuilder
    private func background(pressed: Bool) -> some View {
        switch kind {
        case .primary: (pressed ? Theme.alarm.opacity(0.8) : Theme.alarm)
        case .secondary: (pressed ? Theme.bone.opacity(0.12) : Theme.black)
        case .ghost: Color.clear
        }
    }
}

extension ButtonStyle where Self == BrutalButtonStyle {
    static var brutal: BrutalButtonStyle { BrutalButtonStyle(kind: .primary) }
    static var brutalSecondary: BrutalButtonStyle { BrutalButtonStyle(kind: .secondary) }
    static var brutalGhost: BrutalButtonStyle { BrutalButtonStyle(kind: .ghost, fullWidth: false) }
}

/// Plain tappable rows/cards that still get haptics.
struct HapticPlainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Rectangle())
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { Haptics.impact(.rigid) }
            }
    }
}

extension ButtonStyle where Self == HapticPlainButtonStyle {
    static var hapticPlain: HapticPlainButtonStyle { HapticPlainButtonStyle() }
}

// MARK: - Card

struct BrutalCardModifier: ViewModifier {
    var highlighted: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(Theme.padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface)
            .overlay(
                Rectangle().strokeBorder(highlighted ? Theme.alarm : Theme.border, lineWidth: Theme.hairline)
            )
    }
}

extension View {
    func brutalCard(highlighted: Bool = false) -> some View {
        modifier(BrutalCardModifier(highlighted: highlighted))
    }
}

// MARK: - Labels

/// "// SECTION TITLE" header used on every card.
struct SectionLabel: View {
    let text: String
    var accent: Bool = false

    var body: some View {
        Text("// \(text)")
            .font(Theme.mono(11, .bold))
            .tracking(1.5)
            .textCase(.uppercase)
            .foregroundStyle(accent ? Theme.alarm : Theme.dim)
    }
}

/// Small bordered tag, e.g. "LIFETIME" or "PREVIEW".
struct BrutalTag: View {
    let text: String
    var filled: Bool = false

    var body: some View {
        Text(text)
            .font(Theme.mono(10, .heavy))
            .tracking(1)
            .textCase(.uppercase)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .foregroundStyle(filled ? Theme.black : Theme.alarm)
            .background(filled ? Theme.alarm : .clear)
            .overlay(Rectangle().strokeBorder(Theme.alarm, lineWidth: Theme.hairline))
    }
}

/// Quiet "locked" marker. Red is saved for today's number, main buttons and alarms.
struct LockBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "lock.fill")
            Text("LIFETIME")
        }
        .font(Theme.mono(10, .heavy))
        .foregroundStyle(Theme.dim)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
    }
}

/// 1px horizontal rule.
struct Hairline: View {
    var color: Color = Theme.border
    var body: some View {
        Rectangle().fill(color).frame(height: Theme.hairline)
    }
}

/// Segmented severity meter (4 blocks).
struct SeverityMeter: View {
    let tier: UsageTier

    var body: some View {
        HStack(spacing: 4) {
            ForEach(UsageTier.allCases, id: \.rawValue) { level in
                Rectangle()
                    .fill(level <= tier ? Theme.alarm : Theme.border)
                    .frame(height: 6)
            }
        }
    }
}

/// Full-screen black background used by every screen.
struct BrutalBackground: View {
    var body: some View {
        Theme.black.ignoresSafeArea()
    }
}

// MARK: - Dashboard rows

/// One bordered group of rows separated by hairlines, like a settings list.
struct RowGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(Theme.surface)
        .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
    }
}

/// Icon, title and an optional one-line status. The trailing view is a chevron, a lock,
/// a toggle or a value.
struct RowLabel<Trailing: View>: View {
    let icon: String
    let title: String
    var status: Text? = nil
    var statusColor: Color = Theme.dim
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.bone)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(Theme.body(16, .semibold))
                    .foregroundStyle(Theme.bone)
                if let status {
                    status
                        .font(Theme.mono(11, .bold))
                        .textCase(.uppercase)
                        .foregroundStyle(statusColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .monospacedDigit()
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(minHeight: status == nil ? 52 : 64)
        .contentShape(Rectangle())
    }
}

/// A tappable row that opens something.
struct NavRow: View {
    let icon: String
    let title: String
    let status: Text
    var statusColor: Color = Theme.dim
    var locked: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RowLabel(icon: icon, title: title, status: status, statusColor: statusColor) {
                if locked {
                    LockBadge()
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Theme.faint)
                }
            }
        }
        .buttonStyle(.hapticPlain)
    }
}

/// Grey section heading above a group, e.g. "// PROTECTION".
struct GroupHeading: View {
    let text: String

    var body: some View {
        SectionLabel(text: text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
            .padding(.leading, 2)
    }
}

/// Sheet chrome for the dashboard's detail screens: title, Done, black background.
struct DetailSheet<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    content
                }
                .padding(Theme.padding)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .background(BrutalBackground())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("DONE") { dismiss() }
                        .font(Theme.mono(13, .heavy))
                        .foregroundStyle(Theme.alarm)
                        .buttonStyle(.hapticPlain)
                }
            }
        }
        .presentationBackground(Theme.black)
    }
}
