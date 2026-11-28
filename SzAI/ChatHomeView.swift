import SwiftUI

struct ChatHomeView: View {
    @EnvironmentObject var store: ChatStore
    @State private var draft = ""
    @State private var showHistory = false
    @State private var showModels = false
    @State private var showSettings = false
    @FocusState private var composerFocused: Bool

    private var isCompact: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                VStack(spacing: 0) {
                    chatContent
                    composer
                        .frame(maxWidth: 820)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemBackground))
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showHistory = true } label: {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 18, weight: .medium))
                            .frame(width: 40, height: 40)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("История чатов")
                }
                ToolbarItem(placement: .principal) {
                    Button { showModels = true } label: {
                        HStack(spacing: 6) {
                            Text(modelTitle).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
                        }
                        .frame(maxWidth: 220)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { store.newChat() } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 18, weight: .medium))
                            .frame(width: 40, height: 40)
                    }
                    .accessibilityLabel("Новый чат")
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(Color(uiColor: .systemBackground), for: .navigationBar)
            .sheet(isPresented: $showHistory) { HistoryView().environmentObject(store) }
            .sheet(isPresented: $showModels) { ModelPickerView().environmentObject(store) }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .task { if store.models.isEmpty { await store.refreshModels() } }
            .alert("SzAI", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
                Button("OK") { store.errorMessage = nil }
            } message: { Text(store.errorMessage ?? "") }
        }
    }

    private var chatContent: some View {
        Group {
            if let chat = store.selectedConversation, !chat.messages.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 26) {
                            ForEach(chat.messages) { msg in
                                MessageBubble(message: msg)
                                    .id(msg.id)
                            }
                            if store.isLoading {
                                HStack(spacing: 8) {
                                    ProgressView().controlSize(.small)
                                    Text("SzAI думает…").font(.footnote).foregroundStyle(.secondary)
                                }.padding(.top, 4)
                            }
                        }
                        .padding(.horizontal, horizontalPadding)
                        .padding(.top, 24)
                        .padding(.bottom, 28)
                        .frame(maxWidth: 860)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: chat.messages.count) { _, _ in
                        guard let last = chat.messages.last else { return }
                        withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                    .onChange(of: store.isLoading) { _, loading in
                        if !loading, let last = chat.messages.last {
                            withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
            } else {
                VStack(spacing: 14) {
                    Spacer()
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(LinearGradient(colors: [Color.purple.opacity(0.75), Color.blue.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 64, height: 64)
                        Image(systemName: "sparkles")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(.white)
                    }
                    Text("Чем могу помочь?")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                    Text("Выберите модель и начните диалог")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button { showModels = true } label: {
                        Label("Выбрать модель", systemImage: "cpu")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 16).padding(.vertical, 11)
                            .background(.thinMaterial, in: Capsule())
                    }
                    Spacer()
                    Spacer(minLength: 10)
                }
                .frame(maxWidth: 560)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var horizontalPadding: CGFloat {
        UIDevice.current.userInterfaceIdiom == .pad ? 40 : 18
    }

    private var modelTitle: String {
        store.models.first(where: { $0.id == store.selectedModelID })?.name ?? "SzAI"
    }

    private var composer: some View {
        VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: 10) {
                Button { showSettings = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .medium))
                        .frame(width: 42, height: 42)
                        .background(Color(uiColor: .secondarySystemBackground), in: Circle())
                }
                .accessibilityLabel("Инструменты и настройки")

                TextField("Сообщение SzAI", text: $draft, axis: .vertical)
                    .lineLimit(1...7)
                    .focused($composerFocused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(minHeight: 44)
                    .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .submitLabel(.send)
                    .onSubmit(sendDraft)

                Button(action: sendDraft) {
                    Image(systemName: store.isLoading ? "stop.fill" : "arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.secondary : Color(uiColor: .systemBackground))
                        .frame(width: 42, height: 42)
                        .background(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color(uiColor: .tertiarySystemFill) : Color(uiColor: .label), in: Circle())
                }
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.selectedModelID == nil || store.isLoading)
                .accessibilityLabel("Отправить")
            }
            Text("SzAI может ошибаться. Проверяйте важную информацию.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(Color(uiColor: .systemBackground))
    }

    private func sendDraft() {
        let cleaned = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !store.isLoading else { return }
        draft = ""
        composerFocused = false
        Task { await store.send(cleaned) }
    }
}

struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if message.role == "user" {
                HStack {
                    Spacer(minLength: 24)
                    Text(message.content)
                        .textSelection(.enabled)
                        .font(.body)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            } else {
                if let name = message.modelName {
                    Text(name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Text(message.content)
                    .font(.body)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
