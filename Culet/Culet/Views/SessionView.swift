import SwiftUI

struct SessionView: View {
    @Environment(SessionStore.self) private var store
    @Binding var selection: AppTab
    @Binding var confirmingEnd: Bool

    var body: some View {
        NavigationStack {
            Group {
                if let session = store.session, let prompt = session.prompt {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 26) {
                            HStack(alignment: .bottom) {
                                Text(session.title).font(.system(.largeTitle, weight: .light)).tracking(-1.2)
                                Spacer(minLength: 8)
                                VStack(alignment: .trailing, spacing: 5) {
                                    Text(timerInterval: session.startedAt...session.endsAt, countsDown: true)
                                        .font(.system(.title3, design: .monospaced, weight: .ultraLight))
                                        .monospacedDigit().fixedSize()
                                    Eyebrow(text: "Remaining")
                                }
                            }.padding(.top, 18)

                            Picker("Conversation direction", selection: Binding(
                                get: { session.state.kind },
                                set: { value in Task { await store.next(kind: value) } }
                            )) {
                                ForEach(PromptKind.allCases) { stage in
                                    Text(stage.rawValue).tag(stage).disabled(!session.deck.contains { $0.kind == stage })
                                }
                            }.pickerStyle(.segmented).disabled(store.isBusy)

                            let isSaved = store.isSaved(prompt)
                            let colors = CuletPalette.sceneColors(for: session.resolvedSceneID, fallback: session.colorIndex ?? 0)
                            PromptCard(prompt: prompt, color: colors.primary, secondaryColor: colors.secondary) {
                                Button {
                                    Task { await store.toggleSavedPrompt(prompt) }
                                } label: {
                                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(.white)
                                        .frame(width: 36, height: 36)
                                        .glassEffect(.regular.interactive(), in: .circle)
                                        .frame(width: 44, height: 44)
                                        .contentShape(.rect)
                                }
                                .buttonStyle(.plain).disabled(store.isBusy)
                                .accessibilityLabel(isSaved ? "Remove saved prompt" : "Save prompt")
                                .accessibilityIdentifier("save-prompt")
                            }

                            VStack(spacing: 12) {
                                Button {
                                    Task { await store.next() }
                                } label: {
                                    HStack(spacing: 12) {
                                        Text("Another idea")
                                        Image(systemName: "arrow.up.right").font(.caption)
                                    }
                                }
                                .buttonStyle(PrimaryActionStyle()).disabled(store.isBusy)
                                .accessibilityIdentifier("next-prompt")

                                Button(role: .destructive) {
                                    confirmingEnd = true
                                } label: {
                                    Text("End Session")
                                        .font(.body)
                                        .foregroundStyle(.white.opacity(0.78))
                                        .frame(maxWidth: .infinity, minHeight: 48)
                                        .contentShape(.rect)
                                }
                                .buttonStyle(.plain).disabled(store.isBusy)
                                .accessibilityIdentifier("end-session")
                            }
                        }.padding(.horizontal, 24).padding(.bottom, 16)
                    }.scrollIndicators(.hidden)
                } else {
                    emptySession
                }
            }
                .culetScreen()
                .navigationTitle("Session").navigationBarTitleDisplayMode(.inline)
                .sheet(isPresented: $confirmingEnd) {
                    EndSessionSheet(isBusy: store.isBusy,
                                    onKeepGoing: { confirmingEnd = false }) {
                        Task {
                            await store.end()
                            confirmingEnd = false
                        }
                    }
                    .presentationDetents([.height(280)])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(36)
                    .presentationBackground {
                        CuletCardSurface(tint: CuletPalette.color(at: store.session?.colorIndex ?? 0).opacity(0.3),
                                         secondaryTint: .black, cornerRadius: 36)
                    }
                    .interactiveDismissDisabled(store.isBusy)
                    .preferredColorScheme(.dark)
                }
                .onChange(of: store.session?.id) { _, id in
                    if id == nil { confirmingEnd = false }
                }
        }
    }

    private var emptySession: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 24) {
                    SessionEmptyCardStack()

                    VStack(spacing: 12) {
                        Text("A moment to connect.")
                            .font(.system(.largeTitle, weight: .light))
                            .tracking(-1)
                        Text("Choose a scene to begin.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)

                    Button("Find your occasion", systemImage: "arrow.up.right") {
                        selection = .home
                    }
                    .buttonStyle(SessionOccasionButtonStyle())
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 60)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollIndicators(.hidden)
        }
        .background {
            LinearGradient(
                stops: [
                    .init(color: Color(red: 48.0 / 255, green: 94.0 / 255, blue: 130.0 / 255), location: 0),
                    .init(color: Color(red: 64.0 / 255, green: 120.0 / 255, blue: 159.0 / 255), location: 0.22),
                    .init(color: Color(red: 209.0 / 255, green: 220.0 / 255, blue: 225.0 / 255), location: 0.53),
                    .init(color: Color(red: 161.0 / 255, green: 199.0 / 255, blue: 211.0 / 255), location: 0.75),
                    .init(color: Color(red: 140.0 / 255, green: 165.0 / 255, blue: 209.0 / 255), location: 1)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .mask {
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(187.0 / 255), location: 0),
                        .init(color: .clear, location: 0.52)
                    ],
                    startPoint: .bottom, endPoint: .top
                )
            }
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .toolbarBackground(.hidden, for: .navigationBar)
    }
}

private struct SessionOccasionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .multilineTextAlignment(.center)
            .foregroundStyle(CuletTheme.ink)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .frame(minHeight: 46)
            .background {
                Capsule().fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color(red: 53.0 / 255, green: 89.0 / 255, blue: 113.0 / 255), location: 0),
                            .init(color: Color(red: 41.0 / 255, green: 71.0 / 255, blue: 100.0 / 255), location: 0.55),
                            .init(color: Color(red: 56.0 / 255, green: 77.0 / 255, blue: 114.0 / 255), location: 1)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay {
                    Capsule().fill(.black.opacity(configuration.isPressed ? 0.20 : 0))
                }
            }
            .overlay {
                Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1)
            }
            .contentShape(.capsule)
    }
}

private struct SessionEmptyCardStack: View {
    var body: some View {
        ZStack {
            SessionEmptyBackCard(highlight: Color(red: 164.0 / 255, green: 203.0 / 255, blue: 215.0 / 255).opacity(0.80),
                                 middle: Color(red: 36.0 / 255, green: 68.0 / 255, blue: 84.0 / 255))
                .frame(width: 65, height: 69)
                .rotationEffect(.degrees(-12))
                .offset(x: -37)

            SessionEmptyBackCard(highlight: Color(red: 71.0 / 255, green: 127.0 / 255, blue: 167.0 / 255).opacity(235.0 / 255),
                                 middle: Color(red: 32.0 / 255, green: 56.0 / 255, blue: 73.0 / 255))
                .frame(width: 65, height: 69)
                .rotationEffect(.degrees(12))
                .offset(x: 37)

            Image(decorative: "CuletMark")
                .resizable()
                .scaledToFit()
                .frame(width: 39, height: 47)
                .frame(width: 71, height: 77)
                .background(Color(red: 0.067, green: 0.082, blue: 0.106), in: .rect(cornerRadius: 18))
                .overlay {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(.white.opacity(0.20), lineWidth: 1)
                }
        }
        .frame(width: 212, height: 103)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Same colors as the web Session empty-state cards; no changes to scene cards.
private struct SessionEmptyBackCard: View {
    let highlight: Color
    let middle: Color
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let base = Color(red: 15.0 / 255, green: 21.0 / 255, blue: 27.0 / 255)

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                base
                if reduceTransparency {
                    middle
                } else {
                    RadialGradient(stops: [
                        .init(color: highlight, location: 0),
                        .init(color: middle, location: 0.60),
                        .init(color: base, location: 1)
                    ], center: .init(x: 0.88, y: 0.16), startRadius: 0,
                       endRadius: hypot(geometry.size.width * 0.88, geometry.size.height * 0.84))
                }
            }
        }
        .clipShape(.rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.145), lineWidth: 1))
    }
}

private struct EndSessionSheet: View {
    let isBusy: Bool
    let onKeepGoing: () -> Void
    let onEnd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("End this session?")
                .font(.system(.title2, weight: .light)).tracking(-0.5)
                .padding(.top, 12)
            Button(action: onEnd) {
                HStack(spacing: 10) {
                    if isBusy { ProgressView().tint(.black) }
                    Text("End session")
                }
            }
            .buttonStyle(PrimaryActionStyle()).disabled(isBusy)
            .accessibilityIdentifier("confirm-end-session")
            Button(action: onKeepGoing) {
                Text("Keep going")
                    .font(.system(.subheadline, weight: .medium)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.85), lineWidth: 1))
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain).disabled(isBusy).accessibilityIdentifier("keep-session")
        }
        .padding(26).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
    }
}
