import SwiftUI

struct PrepareView: View {
    @Environment(SessionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("culet.defaultMinutes") private var defaultMinutes = SessionTiming.defaultDuration
    @AppStorage("culet.defaultPromptRotation") private var defaultRotation = SessionTiming.defaultPromptInterval
    @AppStorage("culet.discreet") private var discreet = false
    @AppStorage("culet.myPromptsOnly") private var myPromptsOnly = false
    @State private var needsPersonalPrompt = false
    @State private var writingPersonalPrompt = false
    @State private var writeAfterGuidanceDismisses = false
    let situation: Situation
    let onStarted: () -> Void
    @State private var minutes = SessionTiming.defaultDuration
    @State private var rotation = SessionTiming.defaultPromptInterval
    @State private var kind: PromptKind = .open
    @State private var library = PromptLibraryStore()
    @State private var loadedDefaults = false
    @State private var headerWidth: CGFloat = 0

    private var deck: [ConversationPrompt] { library.deck(for: situation, personalOnly: myPromptsOnly) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 25) {
                VStack(alignment: .leading, spacing: 12) {
                    Eyebrow(text: situation.category)
                    Text(situation.title).font(.system(.largeTitle, weight: .light)).tracking(-1.2)
                    Text(situation.subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.5))
                }.padding(.top, 16)

                VStack(alignment: .leading, spacing: 8) {
                    if let preview = deck.first(where: { $0.kind == kind }) {
                        let colors = CuletPalette.sceneColors(for: situation.id, fallback: situation.colorIndex)
                        PromptCard(prompt: preview, color: colors.primary,
                                   secondaryColor: colors.secondary, hintMode: discreet)
                    }
                    if deck.isEmpty {
                        Text("Add a prompt in Prompt Library to begin.")
                            .font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 24)
                    }
                }

                VStack(alignment: .leading, spacing: 20) {
                    SessionTimeRow(title: "Duration", identifier: "session-duration", minutes: $minutes)
                    Divider().overlay(.white.opacity(0.05))
                    SessionTimeRow(title: "Prompt interval", identifier: "session-prompt-interval", minutes: $rotation)
                    Divider().overlay(.white.opacity(0.05))
                    NavigationLink {
                        PromptLibraryView(situation: situation).environment(library)
                    } label: {
                        HStack(spacing: 12) {
                            Text("Prompt Library")
                            Spacer(minLength: 8)
                            Text("\(deck.count) prompts").foregroundStyle(CuletTheme.ink)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("open-prompt-library")
                    Divider().overlay(.white.opacity(0.05))
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Conversation direction").font(.subheadline).foregroundStyle(.secondary)
                        Picker("Starting point", selection: $kind) {
                            ForEach(PromptKind.allCases) { stage in
                                Text(stage.rawValue).tag(stage).disabled(!deck.contains { $0.kind == stage })
                            }
                        }.pickerStyle(.segmented)
                    }
                    Divider().overlay(.white.opacity(0.05))
                    Toggle(isOn: $discreet) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Hint Mode").font(.subheadline)
                            Text("Replace full questions with brief topic cues.").font(.caption).foregroundStyle(.secondary)
                        }
                    }.accessibilityIdentifier("hint-mode-toggle")
                    Divider().overlay(.white.opacity(0.05))
                    MyPromptsOnlyToggle(library: library, situation: situation)
                }.padding(.horizontal, 4).padding(.bottom, 20)
            }.padding(.horizontal, 24)
        }
        .culetScreen().navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { headerWidth = $0 }
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                ZStack {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .medium))
                                .frame(width: 44, height: 44)
                                .glassEffect(.regular.interactive(), in: .circle)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Back")
                        .accessibilityIdentifier("prepare-back")
                        Spacer(minLength: 8)
                        Color.clear.frame(width: 44, height: 44)
                            .accessibilityHidden(true)
                    }
                    Text("Set the scene")
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(width: max(60, headerWidth - 152))
                        .allowsHitTesting(false)
                }
                .frame(width: max(0, headerWidth - 32), height: 44)
                .tint(CuletTheme.ink)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                if store.session != nil {
                    Text("End your current session to start a new one.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    Button("Continue current session", action: onStarted)
                        .buttonStyle(PrimaryActionStyle())
                } else {
                    Button {
                        library.reload()
                        if myPromptsOnly && deck.isEmpty && !library.loadFailed {
                            needsPersonalPrompt = true
                            return
                        }
                        Task {
                            if await store.start(situation: situation, minutes: minutes, kind: kind, discreet: discreet, rotation: rotation) {
                                onStarted()
                            }
                        }
                    } label: {
                        HStack {
                            if store.isBusy { ProgressView().tint(.black) }
                            Text("Start session")
                            Image(systemName: "arrow.up.right").font(.caption)
                        }
                    }.buttonStyle(PrimaryActionStyle()).disabled(store.isBusy || (!myPromptsOnly && deck.isEmpty) || library.loadFailed)
                        .accessibilityIdentifier("start-session")
                }
            }.padding(.horizontal, 24).padding(.vertical, 12)
                .background(CuletTheme.background.opacity(0.94))
        }
        .sheet(isPresented: $needsPersonalPrompt, onDismiss: {
            if writeAfterGuidanceDismisses {
                writeAfterGuidanceDismisses = false
                writingPersonalPrompt = true
            }
        }) {
            PersonalPromptGuidanceSheet(
                title: "Add a prompt for this scene",
                message: "My Prompts Only is on. Write a prompt for this scene before starting.",
                onWrite: { writeAfterGuidanceDismisses = true; needsPersonalPrompt = false },
                onCancel: { needsPersonalPrompt = false })
        }
        .fullScreenCover(isPresented: $writingPersonalPrompt, onDismiss: { library.reload() }) {
            NavigationStack {
                PromptEditorView(situation: situation, prompt: nil, initialKind: kind).environment(library)
            }.preferredColorScheme(.dark)
        }
        .onAppear {
            library.reload()
            guard !loadedDefaults else { return }
            loadedDefaults = true
            minutes = SessionTiming.validMinutes(defaultMinutes, fallback: SessionTiming.defaultDuration)
            rotation = SessionTiming.validMinutes(defaultRotation, fallback: SessionTiming.defaultPromptInterval)
        }
        .onChange(of: deck, initial: true) { _, prompts in
            if !prompts.contains(where: { $0.kind == kind }), let first = prompts.first { kind = first.kind }
        }
    }
}
