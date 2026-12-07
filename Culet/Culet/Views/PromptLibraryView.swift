import SwiftUI

struct PromptLibraryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SessionStore.self) private var sessions
    @Environment(PromptLibraryStore.self) private var library
    let situation: Situation
    @State private var editor: PromptEditorRoute?
    @State private var showingGenerator = false
    @State private var selectedKind: PromptKind?
    @State private var revealedPromptID: String?

    private var visiblePrompts: [ConversationPrompt] {
        library.deck(for: situation).filter { selectedKind == nil || $0.kind == selectedKind }
    }

    var body: some View {
        List {
            libraryHeader
                .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(situation.title == "Networking Event" ? "Networking" : situation.title)
                        .font(.system(.largeTitle, weight: .light)).tracking(-0.8)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(situation.id == "network" ? "A few words to start a connection." : situation.subtitle)
                        .font(.subheadline).foregroundStyle(BlueLighting.silver.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(spacing: 9) {
                    Button { editor = .init(prompt: nil, initialKind: selectedKind ?? .open) } label: {
                        creationRow("Write Prompts", detail: "Make room for your own questions.", icon: "pencil.line")
                    }.accessibilityIdentifier("write-own-prompt")
                    Button { showingGenerator = true } label: {
                        creationRow("Generate Prompts", detail: "Find a fresh conversation starter.", icon: "sparkles")
                    }.accessibilityIdentifier("generate-prompts")
                }
                .buttonStyle(.plain)
                if sessions.session?.resolvedSceneID == situation.id {
                    Text("Changes apply to your next session.").font(.caption).foregroundStyle(.secondary)
                }
                if library.loadFailed {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your library couldn’t be loaded.").font(.subheadline)
                        Button("Try again") { library.reload() }
                    }
                }
                if let message = library.errorMessage {
                    Text(message).font(.caption).foregroundStyle(.secondary)
                }
                HStack {
                    Text("Prompts")
                        .font(.subheadline).foregroundStyle(CuletTheme.ink)
                    Spacer()
                    Picker("Conversation stage", selection: $selectedKind) {
                        Text("All").tag(nil as PromptKind?)
                        ForEach(PromptKind.allCases) { kind in
                            Text(kind.rawValue).tag(Optional(kind))
                        }
                    }
                    .pickerStyle(.menu).labelsHidden().font(.subheadline).tint(CuletTheme.ink)
                    .fixedSize()
                    .accessibilityLabel("Filter conversation stage")
                    .accessibilityValue(selectedKind?.rawValue ?? "All")
                    .accessibilityIdentifier("library-stage-filter")
                }
                .padding(.top, 8)
            }
            .padding(.top, 24)
            .listRowInsets(EdgeInsets(top: 0, leading: 25, bottom: 7, trailing: 25))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            ForEach(visiblePrompts) { prompt in
                LibraryPromptCard(prompt: prompt, revealedPromptID: $revealedPromptID,
                                  onEdit: { editor = .init(prompt: prompt) },
                                  onDelete: { deletePrompt(prompt) })
                    .padding(.vertical, 6)
                    .listRowInsets(EdgeInsets(top: 0, leading: 25, bottom: 0, trailing: 25))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                .accessibilityAction(named: "Edit") { editor = .init(prompt: prompt) }
                .accessibilityAction(named: "Delete") { deletePrompt(prompt) }
            }
            if visiblePrompts.isEmpty, !library.loadFailed {
                ContentUnavailableView(selectedKind.map { "No \($0.rawValue.lowercased()) prompts yet." }
                                       ?? "A little room for ideas.", systemImage: "text.bubble",
                                       description: Text("Write a prompt or generate something for this occasion."))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain).scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        .listRowSpacing(0)
        .contentMargins(.top, 0, for: .scrollContent)
        .modifier(LibraryBackground(blueFog: true))
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onChange(of: selectedKind) { _, _ in revealedPromptID = nil }
        .fullScreenCover(item: $editor) { route in
            NavigationStack {
                PromptEditorView(situation: situation, prompt: route.prompt, initialKind: route.initialKind)
                    .environment(library)
            }.preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $showingGenerator) {
            NavigationStack {
                GeneratePromptView(situation: situation, initialKind: selectedKind ?? .open) { showingGenerator = false }
                    .environment(library)
            }.preferredColorScheme(.dark)
        }
    }
    // The web header is part of the scrolling content, with no opaque toolbar panel.
    private var libraryHeader: some View {
        ZStack {
            Text("Prompt Library")
                .font(.system(size: 16, weight: .medium))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("prompt-library-header")
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 19, weight: .regular))
                        .frame(width: 44, height: 44)
                        .background(LinearGradient(colors: [.white.opacity(0.08), .white.opacity(0.02)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing), in: .circle)
                        .overlay(Circle().strokeBorder(.white.opacity(0.19), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
                .accessibilityIdentifier("library-back")
                Spacer()
            }
        }
        .frame(height: 64)
    }

    private func creationRow(_ title: String, detail: String, icon: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(BlueLighting.mist)
                .frame(width: 34, height: 34)
                .background(BlueLighting.mist.opacity(0.06), in: RoundedRectangle(cornerRadius: 11))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(.subheadline, weight: .medium))
                Text(detail).font(.caption).foregroundStyle(BlueLighting.silver.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(BlueLighting.silver.opacity(0.65))
                .accessibilityHidden(true)
        }
        .foregroundStyle(CuletTheme.ink)
        .padding(14).frame(maxWidth: .infinity, minHeight: 66)
        .background(LinearGradient(
            colors: [BlueLighting.mist.opacity(0.09), BlueLighting.midBlue.opacity(0.04)],
            startPoint: .leading, endPoint: .trailing
        ), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15)
            .strokeBorder(BlueLighting.mist.opacity(0.17), lineWidth: 0.7))
        .contentShape(RoundedRectangle(cornerRadius: 15))
    }

    private func deletePrompt(_ prompt: ConversationPrompt) {
        if library.delete(prompt, in: situation) {
            SavedPrompts.shared.setSaved(false, for: prompt)
        }
    }
}

/// The card moves left to reveal glass actions on its right.
private struct LibraryPromptCard: View {
    let prompt: ConversationPrompt
    @Binding var revealedPromptID: String?
    let onEdit: () -> Void
    let onDelete: () -> Void
    @State private var dragOffset: CGFloat = 0
    @State private var dragging = false
    private let revealWidth: CGFloat = 120
    private var isRevealed: Bool { revealedPromptID == prompt.id }
    private var offset: CGFloat { dragging ? dragOffset : (isRevealed ? revealWidth : 0) }

    var body: some View {
        ZStack(alignment: .trailing) {
            if offset > 0 {
                HStack(spacing: 10) {
                    action("Edit", icon: "pencil", tint: CuletTheme.accent, perform: onEdit)
                    action("Delete", icon: "trash", tint: Color(red: 0.85, green: 0.49, blue: 0.51), perform: onDelete)
                }
                .padding(.trailing, 2)
                .opacity(min(1, offset / revealWidth))
                .allowsHitTesting(isRevealed && !dragging)
                .accessibilityHidden(!isRevealed)
                .zIndex(1)
            }
            VStack(alignment: .leading, spacing: 16) {
                Text(prompt.text)
                    .font(.body).tracking(-0.15).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if prompt.source == .yours {
                    HStack(spacing: 7) {
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(CuletTheme.accent)
                            .accessibilityHidden(true)
                        Text("Written by you")
                            .font(.caption)
                            .foregroundStyle(BlueLighting.silver.opacity(0.85))
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 102, alignment: .leading)
            .background(LinearGradient(
                colors: [BlueLighting.silver.opacity(0.082), BlueLighting.mist.opacity(0.063)],
                startPoint: .top, endPoint: .bottom
            ), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 15)
                .strokeBorder(BlueLighting.mist.opacity(0.063), lineWidth: 0.7))
            .contentShape(.rect(cornerRadius: 15))
            .offset(x: -offset)
            .onTapGesture { close() }
            .simultaneousGesture(
                DragGesture(minimumDistance: 18)
                    .onChanged { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        if !dragging {
                            dragging = true
                            if !isRevealed { revealedPromptID = nil }
                        }
                        let origin: CGFloat = isRevealed ? revealWidth : 0
                        dragOffset = min(revealWidth, max(0, origin - value.translation.width))
                    }
                    .onEnded { value in
                        guard dragging else { return }
                        let projected = dragOffset - (value.predictedEndTranslation.width - value.translation.width) * 0.2
                        withAnimation(.snappy(duration: 0.24)) {
                            revealedPromptID = projected > revealWidth * 0.45 ? prompt.id : nil
                            dragging = false
                        }
                    }
            )
        }
        .clipped()
        .accessibilityIdentifier("library-prompt-\(prompt.id)")
    }

    private func close() {
        withAnimation(.snappy(duration: 0.24)) { revealedPromptID = nil }
    }

    private func action(_ title: String, icon: String, tint: Color, perform: @escaping () -> Void) -> some View {
        Button {
            close()
            perform()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 48, height: 48)
                .contentShape(.circle)
                .glassEffect(.regular.interactive(), in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier("library-action-\(title.lowercased())")
    }
}

private struct PromptEditorRoute: Identifiable {
    let id = UUID()
    let prompt: ConversationPrompt?
    var initialKind: PromptKind = .open
}

struct PromptEditorView: View {
    @Environment(PromptLibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss
    let situation: Situation
    let prompt: ConversationPrompt?
    @State private var text: String
    @State private var stage: PromptKind
    @State private var error: String?
    @FocusState private var editingText: Bool

    init(situation: Situation, prompt: ConversationPrompt?, initialKind: PromptKind) {
        self.situation = situation
        self.prompt = prompt
        _text = State(initialValue: prompt?.text ?? "")
        _stage = State(initialValue: prompt?.kind ?? initialKind)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                LibraryHeading(title: prompt == nil ? "Write your own" : "Edit prompt", scene: situation.title)
                    .padding(.bottom, 12)
                VStack(alignment: .leading, spacing: 16) {
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("What would you like to ask?").foregroundStyle(.white.opacity(0.40))
                                .padding(.top, 8).padding(.leading, 5).allowsHitTesting(false)
                        }
                        TextEditor(text: $text)
                            .frame(minHeight: 155)
                            .scrollContentBackground(.hidden)
                            .focused($editingText)
                            .accessibilityLabel("Your prompt")
                            .accessibilityIdentifier("prompt-editor-text")
                    }.font(.body).lineSpacing(3)
                    if text.count > PromptContent.maximumLength {
                        Text("\(text.count)/\(PromptContent.maximumLength) characters")
                            .font(.caption).foregroundStyle(.red.opacity(0.85))
                    }
                }
                .padding(17).background(LibraryColors.input, in: .rect(cornerRadius: 19))
                .overlay(RoundedRectangle(cornerRadius: 19).strokeBorder(.white.opacity(0.15), lineWidth: 0.7))

                HStack {
                    Text("Conversation stage").font(.subheadline).foregroundStyle(CuletTheme.ink)
                    Spacer()
                    Picker("Conversation stage", selection: $stage) {
                        ForEach(PromptKind.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.menu).labelsHidden().font(.subheadline).tint(CuletTheme.ink)
                    .fixedSize()
                    .accessibilityIdentifier("prompt-editor-stage")
                }.padding(.vertical, 12)
                if let error { Text(error).font(.caption).foregroundStyle(.secondary) }
            }.padding(.horizontal, 24).padding(.top, 14)
        }
        .scrollDismissesKeyboard(.interactively)
        .modifier(LibraryBackground())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.tint(CuletTheme.ink) }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { editingText = false }
                    .accessibilityIdentifier("finish-prompt-writing")
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                if library.save(text: text, kind: stage, in: situation, replacing: prompt) {
                    // A bookmark keeps its identity if its prompt is edited.
                    if let prompt, SavedPrompts.shared.contains(prompt),
                       let updated = library.deck(for: situation).first(where: { $0.id == prompt.id }) {
                        SavedPrompts.shared.setSaved(false, for: prompt)
                        SavedPrompts.shared.setSaved(true, for: updated)
                    }
                    dismiss()
                } else { error = library.errorMessage }
            } label: {
                Label(prompt == nil ? "Add prompt" : "Save changes", systemImage: prompt == nil ? "plus" : "checkmark")
            }
            .buttonStyle(LibraryActionStyle()).disabled(PromptContent.clean(text).isEmpty || text.count > PromptContent.maximumLength || library.loadFailed)
            .accessibilityIdentifier("save-library-prompt")
            .padding(.horizontal, 24).padding(.vertical, 16).background(CuletTheme.background)
        }
        .onChange(of: text) { _, _ in error = nil }
        .onChange(of: stage) { _, _ in editingText = false }
    }
}

private struct GeneratePromptView: View {
    @Environment(PromptLibraryStore.self) private var library
    let situation: Situation
    let onFinished: () -> Void
    @State private var direction = ""
    @State private var stage: PromptKind = .open
    @State private var generating = false
    @State private var suggestions: [ConversationPrompt] = []
    @State private var selected = Set<String>()
    @State private var showingResults = false
    @State private var error: String?
    @State private var generationError: String?
    @State private var generationTask: Task<Void, Never>?
    @FocusState private var editingDirection: Bool

    init(situation: Situation, initialKind: PromptKind, onFinished: @escaping () -> Void) {
        self.situation = situation
        self.onFinished = onFinished
        _stage = State(initialValue: initialKind)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                LibraryHeading(title: "Generate prompts", scene: situation.title)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("A little direction").font(.subheadline)
                        Text("Optional").font(.caption).foregroundStyle(.secondary)
                    }
                    TextField("e.g. Creative work, hobbies, new ideas…", text: $direction, axis: .vertical)
                        .lineLimit(5...7).font(.body).padding(17)
                        .background(LibraryColors.input, in: .rect(cornerRadius: 19))
                        .overlay(RoundedRectangle(cornerRadius: 19).strokeBorder(.white.opacity(0.15), lineWidth: 0.7))
                        .focused($editingDirection).accessibilityIdentifier("prompt-generation-direction")
                }
                HStack {
                    Text("Conversation stage").font(.subheadline).foregroundStyle(CuletTheme.ink)
                    Spacer()
                    Picker("Conversation stage", selection: $stage) {
                        ForEach(PromptKind.allCases) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.menu).labelsHidden().font(.subheadline).tint(CuletTheme.ink)
                    .fixedSize()
                        .accessibilityIdentifier("generation-stage")
                }.padding(.vertical, 8)
            }.padding(.horizontal, 24).padding(.top, 14)
        }
        .modifier(LibraryBackground())
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { generationTask?.cancel(); onFinished() }.tint(CuletTheme.ink)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: generate) {
                HStack(spacing: 9) {
                    if generating { ProgressView().tint(.white) } else { Image(systemName: "sparkles") }
                    Text(generating ? "Generating…" : "Generate prompts")
                }
            }.buttonStyle(LibraryActionStyle())
                .disabled(generating || direction.count > 300)
                .accessibilityIdentifier("confirm-generate-prompts")
                .padding(.horizontal, 24).padding(.vertical, 16).background(CuletTheme.background)
        }
        .navigationDestination(isPresented: $showingResults) { results }
        .alert("Couldn’t generate prompts", isPresented: Binding(
            get: { generationError != nil }, set: { if !$0 { generationError = nil } }
        )) {
            Button("OK") { generationError = nil }
        } message: { Text(generationError ?? "") }
        .onChange(of: direction) { _, value in
            if value.count > 300 { direction = String(value.prefix(300)) }
        }
        .onDisappear { if !showingResults { generationTask?.cancel() } }
    }

    private var results: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 23) {
                LibraryHeading(title: "Choose prompts to add", scene: situation.title)
                HStack {
                    Text("\(selected.count) selected").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button(selected.count == suggestions.count ? "Deselect all" : "Select all") {
                        selected = selected.count == suggestions.count ? [] : Set(suggestions.map(\.id))
                    }.font(.caption).tint(CuletTheme.ink)
                }
                VStack(spacing: 0) {
                    ForEach(suggestions) { prompt in
                        Button {
                            if !selected.insert(prompt.id).inserted { selected.remove(prompt.id) }
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: selected.contains(prompt.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(BlueLighting.mist).font(.title3)
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(prompt.text).font(.subheadline).lineSpacing(3).multilineTextAlignment(.leading)
                                    PromptTag(title: prompt.kind.rawValue)
                                }
                                Spacer(minLength: 0)
                            }.padding(.vertical, 18).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                        }.buttonStyle(.plain).accessibilityAddTraits(selected.contains(prompt.id) ? .isSelected : [])
                        Divider()
                    }
                }
                if let error { Text(error).font(.caption).foregroundStyle(.secondary) }
            }.padding(.horizontal, 24).padding(.top, 14)
        }
        .modifier(LibraryBackground())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingResults = false; generate() } label: { Text("Try again") }
                    .disabled(generating).tint(CuletTheme.ink)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                if library.add(suggestions.filter { selected.contains($0.id) }, in: situation) {
                    onFinished()
                } else { error = library.errorMessage }
            } label: { Text(selected.count == 1 ? "Add 1 prompt" : "Add \(selected.count) prompts") }
                .buttonStyle(LibraryActionStyle()).disabled(selected.isEmpty || library.loadFailed)
                .accessibilityIdentifier("add-generated-prompts")
                .padding(.horizontal, 24).padding(.vertical, 16).background(CuletTheme.background)
        }
    }

    private func generate() {
        guard !generating else { return }
        editingDirection = false
        generating = true
        error = nil
        generationError = nil
        let kind = stage, guidance = direction
        generationTask = Task { @MainActor in
            defer { generating = false }
            do {
                suggestions = try await PromptGenerator.generate(for: situation, kind: kind, direction: guidance,
                                                                 excluding: library.deck(for: situation) + suggestions)
                selected = Set(suggestions.map(\.id))
                showingResults = true
            } catch is CancellationError {
                return
            } catch {
                self.generationError = (error as? PromptGenerationError)?.localizedDescription
                    ?? "Couldn’t generate prompts this time. Please try again or adjust your direction."
            }
        }
    }
}

private struct LibraryHeading: View {
    let title: String
    let scene: String
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.system(.largeTitle, weight: .light)).tracking(-0.8)
            Text(scene).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

private struct PromptTag: View {
    let title: String
    var isPersonal = false
    var body: some View {
        Text(title).font(.system(size: 11))
            .foregroundStyle(isPersonal ? CuletTheme.accent : Color(red: 0.74, green: 0.80, blue: 0.85))
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(isPersonal ? CuletTheme.accent.opacity(0.09) : BlueLighting.mist.opacity(0.11),
                        in: .rect(cornerRadius: 7))
    }
}

private enum LibraryColors {
    static let input = LinearGradient(colors: [Color(red: 0.09, green: 0.14, blue: 0.18), Color(red: 0.06, green: 0.09, blue: 0.12)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing)
}

private struct LibraryActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .medium))
            .foregroundStyle(CuletTheme.ink).frame(maxWidth: .infinity, minHeight: 47)
            .background(LinearGradient(colors: [BlueLighting.ocean.opacity(0.85), BlueLighting.deep.opacity(0.80)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing), in: .capsule)
            .overlay(Capsule().strokeBorder(BlueLighting.mist.opacity(0.33), lineWidth: 0.8))
            .opacity(!isEnabled ? 0.4 : (configuration.isPressed ? 0.7 : 1))
    }
}

private struct LibraryBackground: ViewModifier {
    var blueFog = false
    func body(content: Content) -> some View {
        content.foregroundStyle(CuletTheme.ink)
            .background {
                if blueFog {
                    CuletTheme.background.ignoresSafeArea()
                        .overlay(alignment: .topLeading) {
                            GeometryReader { geometry in
                                let radius = max(geometry.size.width * 1.1, 1)
                                RadialGradient(stops: [
                                    .init(color: BlueLighting.midBlue.opacity(0.61), location: 0),
                                    .init(color: BlueLighting.deep.opacity(0.34), location: 0.52),
                                    .init(color: .clear, location: 1)
                                ], center: .topLeading, startRadius: 0, endRadius: radius)
                                .frame(height: radius)
                                .scaleEffect(x: 1, y: 340 / radius, anchor: .top)
                            }
                            .frame(height: 340)
                            .ignoresSafeArea(edges: .top)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                        }
                } else {
                CuletTheme.background.ignoresSafeArea()
                    .overlay(alignment: .topLeading) {
                        LinearGradient(stops: [
                            .init(color: BlueLighting.mist.opacity(0.34), location: 0),
                            .init(color: BlueLighting.midBlue.opacity(0.25), location: 0.30),
                            .init(color: BlueLighting.deep.opacity(0.15), location: 0.52),
                            .init(color: .clear, location: 0.92)
                        ], startPoint: .topLeading, endPoint: .bottomTrailing)
                            .frame(height: 340)
                            .mask {
                                LinearGradient(stops: [.init(color: .black, location: 0),
                                                       .init(color: .black, location: 0.55),
                                                       .init(color: .clear, location: 1)],
                                               startPoint: .top, endPoint: .bottom)
                            }
                            .ignoresSafeArea(edges: .top)
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
    }
}

/// Shared preference and empty-library guidance used by both settings surfaces.
struct MyPromptsOnlyToggle: View {
    let library: PromptLibraryStore
    var situation: Situation? = nil
    @AppStorage("culet.myPromptsOnly") private var enabled = false
    @State private var needsPrompt = false
    @State private var writing = false
    @State private var loadError = false
    @State private var writeAfterPromptDismisses = false

    var body: some View {
        Toggle(isOn: Binding(get: { enabled }, set: { value in
            guard value else { enabled = false; return }
            library.reload()
            guard !library.loadFailed else { loadError = true; return }
            if library.hasPersonalPrompts {
                enabled = true
            } else {
                needsPrompt = true
            }
        })) {
            VStack(alignment: .leading, spacing: 5) {
                Text("My Prompts Only").font(.subheadline)
                Text("Use only prompts you’ve written.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("my-prompts-only-toggle")
        .sheet(isPresented: $needsPrompt, onDismiss: {
            if writeAfterPromptDismisses {
                writeAfterPromptDismisses = false
                writing = true
            }
        }) {
            PersonalPromptGuidanceSheet(
                title: "Add your first prompt",
                message: "Write a prompt before turning on My Prompts Only.",
                onWrite: { writeAfterPromptDismisses = true; needsPrompt = false },
                onCancel: { needsPrompt = false })
        }
        .alert("Your library couldn’t be loaded", isPresented: $loadError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please try again before turning on My Prompts Only.")
        }
        .fullScreenCover(isPresented: $writing, onDismiss: {
            library.reload()
            if library.hasPersonalPrompts { enabled = true }
        }) {
            NavigationStack {
                if let situation {
                    PromptEditorView(situation: situation, prompt: nil, initialKind: .open)
                        .environment(library)
                } else {
                    ChoosePromptSceneView(onClose: { writing = false })
                        .environment(library)
                }
            }.preferredColorScheme(.dark)
        }
    }
}

struct PersonalPromptGuidanceSheet: View {
    let title: String
    let message: String
    let onWrite: () -> Void
    let onCancel: () -> Void
    @State private var contentHeight: CGFloat = 390

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: "pencil.line")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(CuletTheme.accent)
                .frame(width: 42, height: 42)
                .background(BlueLighting.mist.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.system(.title, weight: .light)).tracking(-0.5)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(.subheadline).foregroundStyle(CuletTheme.ink.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 10) {
                Button(action: onWrite) {
                    Text("Write a Prompt")
                        .font(.system(.subheadline, weight: .medium))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(.white, in: Capsule())
                }
                .buttonStyle(.plain).accessibilityIdentifier("guidance-write-prompt")
                Button(action: onCancel) {
                    Text("Cancel")
                        .font(.system(.subheadline, weight: .medium)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .overlay(Capsule().strokeBorder(.white.opacity(0.85), lineWidth: 1))
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain).accessibilityIdentifier("guidance-cancel")
            }
            .padding(.top, 6)
        }
        .padding(.horizontal, 28).padding(.top, 30).padding(.bottom, 24)
        .foregroundStyle(CuletTheme.ink)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        .presentationDetents([.height(contentHeight)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(30)
        .presentationBackground {
            CuletTheme.background.overlay {
                LinearGradient(colors: [BlueLighting.ocean.opacity(0.48), BlueLighting.deep.opacity(0.26), .clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }.ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
    }
}

private struct ChoosePromptSceneView: View {
    @Environment(PromptLibraryStore.self) private var library
    let onClose: () -> Void
    private let categories = ["Social", "Work & study", "Relationships", "Everyday"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Choose a scene")
                        .font(.system(.largeTitle, weight: .light)).tracking(-0.8)
                        .accessibilityAddTraits(.isHeader)
                    Text("Where would you like to use your prompt?")
                        .font(.subheadline).foregroundStyle(CuletTheme.ink.opacity(0.65))
                }
                .padding(.top, 24).padding(.bottom, 6)

                ForEach(categories, id: \.self) { category in
                    VStack(alignment: .leading, spacing: 12) {
                        Eyebrow(text: category)
                            .accessibilityAddTraits(.isHeader)
                        VStack(spacing: 8) {
                            ForEach(SituationLibrary.all.filter { $0.category == category }) { scene in
                                NavigationLink {
                                    PromptEditorView(situation: scene, prompt: nil, initialKind: .open)
                                        .environment(library)
                                } label: {
                                    HStack(spacing: 13) {
                                        Image(systemName: scene.symbol)
                                            .font(.system(size: 17, weight: .regular))
                                            .foregroundStyle(BlueLighting.mist)
                                            .frame(width: 22)
                                            .accessibilityHidden(true)
                                        Text(scene.title)
                                            .font(.subheadline)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(CuletTheme.ink.opacity(0.55))
                                            .accessibilityHidden(true)
                                    }
                                    .foregroundStyle(CuletTheme.ink)
                                    .padding(.horizontal, 14).padding(.vertical, 14)
                                    .frame(minHeight: 52)
                                    .background(BlueLighting.deep.opacity(0.35),
                                                in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                            .strokeBorder(BlueLighting.mist.opacity(0.12), lineWidth: 0.7)
                                    }
                                    .contentShape(RoundedRectangle(cornerRadius: 15))
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("choose-prompt-scene-\(scene.id)")
                            }
                        }
                    }
                    .padding(.top, 26)
                }
            }
            .padding(.horizontal, 26).padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .modifier(LibraryBackground())
        .navigationTitle("Write Your Own")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .medium))
                        .frame(width: 44, height: 44)
                        .glassEffect(.regular.interactive(), in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
                .accessibilityIdentifier("close-prompt-scene-picker")
            }
            .sharedBackgroundVisibility(.hidden)
        }
    }
}
