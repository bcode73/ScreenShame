import SwiftUI

/// 9:16 "Shame Card" for Instagram Stories / TikTok. Laid out at 360×640 pt and
/// rendered at 3× → 1080×1920 px.
struct ShareCardView: View {
    static let size = CGSize(width: 360, height: 640)

    let minutes: Int
    let persona: Persona
    let roast: String
    var date: Date = .now
    /// Free tier: adds a large diagonal watermark on top of the subtle badge.
    var showsWatermark: Bool = false

    private var tier: UsageTier { UsageTier(minutes: minutes) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Theme.black

            // Giant background numeral
            Text("\(minutes / 60)")
                .font(.system(size: 520, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.alarm.opacity(0.08))
                .offset(x: 70, y: 40)
                .lineLimit(1)

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("DAILY SHAME REPORT")
                        .font(Theme.mono(11, .heavy))
                        .tracking(2)
                        .foregroundStyle(Theme.bone)
                    Spacer()
                    Text(date, format: .dateTime.month(.abbreviated).day().year())
                        .font(Theme.mono(11, .bold))
                        .textCase(.uppercase)
                        .foregroundStyle(Theme.dim)
                }
                Rectangle().fill(Theme.bone).frame(height: 2).padding(.top, 10)

                Spacer()

                Text("I WASTED")
                    .font(Theme.mono(16, .heavy))
                    .tracking(3)
                    .foregroundStyle(Theme.bone)
                Text(ShameTime.format(minutes))
                    .font(.system(size: 88, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.alarm)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text("ON MY PHONE TODAY")
                    .font(Theme.mono(16, .heavy))
                    .tracking(3)
                    .foregroundStyle(Theme.bone)

                HStack(spacing: 4) {
                    ForEach(UsageTier.allCases, id: \.rawValue) { level in
                        Rectangle()
                            .fill(level <= tier ? Theme.alarm : Theme.border)
                            .frame(height: 8)
                    }
                }
                .padding(.top, 18)
                Text("STATUS: \(tier.label)")
                    .font(Theme.mono(11, .heavy))
                    .foregroundStyle(Theme.alarm)
                    .padding(.top, 6)

                Spacer()

                VStack(alignment: .leading, spacing: 10) {
                    Text("“\(roast)”")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.bone)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(persona.displayName.uppercased()) \(persona.emoji)")
                        .font(Theme.mono(11, .bold))
                        .foregroundStyle(Theme.dim)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: 1))

                Text("= \(ShameTime.daysPerYear(minutesPerDay: minutes)) DAYS A YEAR")
                    .font(Theme.mono(12, .heavy))
                    .foregroundStyle(Theme.bone)
                    .padding(.top, 14)

                Spacer().frame(height: 28)

                HStack(spacing: 6) {
                    Rectangle().fill(Theme.alarm).frame(width: 10, height: 10)
                    Text("DOOMROAST")
                        .font(Theme.mono(11, .heavy))
                        .tracking(2)
                        .foregroundStyle(Theme.bone.opacity(0.7))
                    Spacer()
                    Text("HOW BAD IS YOURS?")
                        .font(Theme.mono(9, .bold))
                        .foregroundStyle(Theme.faint)
                }
            }
            .padding(28)

            if showsWatermark {
                Text("DOOMROAST · FREE")
                    .font(Theme.mono(30, .heavy))
                    .foregroundStyle(Theme.bone.opacity(0.10))
                    .rotationEffect(.degrees(-30))
                    .frame(width: Self.size.width, height: Self.size.height)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
    }
}

/// Renders `ShareCardView` to an image for `ShareLink`.
@MainActor
enum ShareCardRenderer {
    static func render(minutes: Int, persona: Persona, roast: String, showsWatermark: Bool) -> UIImage? {
        let card = ShareCardView(minutes: minutes, persona: persona, roast: roast, showsWatermark: showsWatermark)
        let renderer = ImageRenderer(content: card.environment(\.colorScheme, .dark))
        renderer.proposedSize = ProposedViewSize(ShareCardView.size)
        renderer.scale = 3 // 1080 × 1920
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

/// Dashboard section: preview + generate + share.
struct ShareCardSection: View {
    let minutes: Int
    let persona: Persona
    let isPremium: Bool
    let onConfess: () -> Void

    @State private var variant = 0
    @State private var rendered: Image?

    private var roast: String { RoastEngine.roast(minutes: minutes, persona: persona, variant: variant) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel(text: "Shame card")
            Text("Post it and see how your friends compare.")
                .font(Theme.display(22))
                .foregroundStyle(Theme.bone)

            if minutes == 0 {
                Text("No usage tracked yet today. Confess your total or arm the blocker to start tracking.")
                    .font(Theme.mono(12, .medium))
                    .foregroundStyle(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Confess today's total", action: onConfess)
                    .buttonStyle(.brutalSecondary)
            } else {
                HStack(alignment: .top, spacing: 14) {
                    ShareCardView(minutes: minutes, persona: persona, roast: roast, showsWatermark: !isPremium)
                        .scaleEffect(0.38, anchor: .topLeading)
                        .frame(width: ShareCardView.size.width * 0.38, height: ShareCardView.size.height * 0.38, alignment: .topLeading)
                        .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: 1))
                        .allowsHitTesting(false)
                        .accessibilityLabel("Shame card preview: \(ShameTime.format(minutes)). \(roast)")

                    VStack(alignment: .leading, spacing: 10) {
                        Text("1080 × 1920")
                            .font(Theme.mono(10, .bold))
                            .foregroundStyle(Theme.dim)
                        Text("Sized for Stories, TikTok and group chats.")
                            .font(Theme.mono(11, .medium))
                            .foregroundStyle(Theme.dim)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            variant += 1
                            rendered = nil
                        } label: {
                            Label("New roast", systemImage: "shuffle")
                        }
                        .buttonStyle(BrutalButtonStyle(kind: .secondary, fullWidth: true))
                    }
                }

                if let rendered {
                    ShareLink(
                        item: rendered,
                        subject: Text("My Doomroast"),
                        message: Text("I wasted \(ShameTime.format(minutes)) on my phone today. 💀 Get roasted too: \(AppLinks.appStore.absoluteString) #Doomroast"),
                        preview: SharePreview("I wasted \(ShameTime.format(minutes)) today", image: rendered)
                    ) {
                        Label("Share to Stories", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.brutal)
                } else {
                    Button {
                        generate()
                    } label: {
                        Label("Generate Shame Card", systemImage: "bolt.fill")
                    }
                    .buttonStyle(.brutal)
                }
            }
        }
        .brutalCard()
        .onChange(of: minutes) { _, _ in rendered = nil }
        .onChange(of: persona) { _, _ in rendered = nil }
        .onChange(of: isPremium) { _, _ in rendered = nil }
    }

    private func generate() {
        guard let image = ShareCardRenderer.render(
            minutes: minutes, persona: persona, roast: roast, showsWatermark: !isPremium
        ) else {
            Haptics.error()
            return
        }
        rendered = Image(uiImage: image)
        Haptics.success()
    }
}
