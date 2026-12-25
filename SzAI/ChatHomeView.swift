import SwiftUI
import UIKit

struct ChatHomeView: View {
    @EnvironmentObject var store: ChatStore
    @State private var draft = ""
    @State private var showChatMenu = false
    @State private var showModels = false
    @State private var showSettings = false
    @State private var showXRAY = false
    @State private var showDark = false
    @State private var showUpdateNotice = false
    @StateObject private var updater = SzAIUpdateService.shared
    @State private var chatSearch = ""
    @State private var renameChatID: UUID?
    @State private var renameDraft = ""
    @State private var showRenameAlert = false
    @State private var confirmDeleteChatID: UUID?
    @State private var showDeleteChatAlert = false
    @FocusState private var composerFocused: Bool

    private var visibleConversations: [Conversation] {
        guard !chatSearch.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return store.conversations }
        return store.conversations.filter { chat in
            chat.title.localizedCaseInsensitiveContains(chatSearch) ||
            chat.messages.contains { $0.content.localizedCaseInsensitiveContains(chatSearch) }
        }
    }

    private var modelTitle: String {
        store.models.first(where: { $0.id == store.selectedModelID })?.name ?? "Выбрать модель"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemBackground).ignoresSafeArea()
                IridescentBackdrop(strength: 0.10).ignoresSafeArea()
                VStack(spacing: 0) {
                    workspaceHeader
                    chatContent
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) { composer }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        composerFocused = false
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) { showChatMenu = true }
                    } label: {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 18, weight: .medium))
                            .frame(width: 42, height: 42)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .accessibilityLabel("Открыть чаты")
                }
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        SzAILogo(size: 25)
                        Text("SzAI").font(.system(size: 18, weight: .semibold))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { store.newChat() } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 17, weight: .medium))
                            .frame(width: 42, height: 42)
                            .background(Color.blue.gradient, in: Circle())
                    }
                    .accessibilityLabel("Новый чат")
                }
            }
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .sheet(isPresented: $showModels) {
                ModelPickerView().environmentObject(store)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showSettings) { SettingsView().environmentObject(updater) }
            .fullScreenCover(isPresented: $showXRAY) {
                XRAYView().environmentObject(store)
            }
            .fullScreenCover(isPresented: $showDark) {
                DarkView().environmentObject(store)
            }
            .overlay {
                if showChatMenu {
                    chatDrawer.transition(.opacity).zIndex(10)
                }
            }
            .task {
                if store.selectedID == nil { store.newChat() }
                if store.models.isEmpty { await store.refreshModels() }
                await updater.check()
                if updater.shouldShowUpdateNotice { showUpdateNotice = true }
            }
            .alert("Доступна новая версия SzAI \(updater.release?.tag_name ?? "")", isPresented: $showUpdateNotice) {
                Button("Обновиться") {
                    if let url = updater.releaseURL() { UIApplication.shared.open(url) }
                }
                Button("Пропустить эту версию", role: .destructive) { updater.skipCurrentRelease() }
                Button("Позже", role: .cancel) {}
            } message: {
                Text(updater.releaseNotes())
            }
            .alert("SzAI", isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )) {
                Button("OK") { store.errorMessage = nil }
            } message: {
                Text(store.errorMessage ?? "")
            }
        }
        .preferredColorScheme(.dark)
    }

    private var workspaceHeader: some View {
        HStack {
            Text("Чаты").font(.system(size: 16, weight: .semibold))
            Spacer()
            Button { showDark = true } label: {
                Label("Dark", systemImage: "waveform")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(LinearGradient(colors: [.black, .gray, .purple], startPoint: .leading, endPoint: .trailing), in: Capsule())
            }
            .buttonStyle(.plain)
            Button { showXRAY = true } label: {
                Label("XRAY", systemImage: "waveform")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing), in: Capsule())
            }
            .buttonStyle(.plain)
            Button { showSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var chatContent: some View {
        Group {
            if let chat = store.selectedConversation, !chat.messages.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 26) {
                            ForEach(chat.messages) { msg in
                                MessageBubble(
                                    message: msg,
                                    conversationID: chat.id,
                                    isLastAssistantMessage: msg.role == "assistant" && msg.id == chat.messages.last?.id
                                )
                                .id(msg.id)
                            }
                            if store.isLoading {
                                HStack(spacing: 8) {
                                    ThinkingDots()
                                    Text("SzAI думает…").font(.footnote).foregroundStyle(.secondary)
                                }.padding(.top, 4)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 22)
                        .padding(.bottom, 28)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: chat.messages.count) { _, _ in
                        guard let last = chat.messages.last else { return }
                        withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            } else {
                VStack(spacing: 14) {
                    Spacer()
                    SzAILogo(size: 82).shadow(color: .blue.opacity(0.18), radius: 24)
                    Text("Чем могу помочь?")
                        .font(.system(size: 27, weight: .semibold, design: .rounded))
                    Text("Выберите бесплатную модель и начните диалог")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    modelChip
                    Spacer()
                    Spacer(minLength: 8)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var modelChip: some View {
        Button { showModels = true } label: {
            HStack(spacing: 7) {
                Image(systemName: "cpu")
                Text(modelTitle).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption2)
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var composer: some View {
        VStack(spacing: 8) {
            HStack {
                Button { showModels = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "cpu")
                        Text(modelTitle).lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 11).padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
                Spacer()
                Text("Только бесплатные модели").font(.caption2).foregroundStyle(.tertiary)
            }
            HStack(alignment: .bottom, spacing: 10) {
                Menu {
                    Button { showSettings = true } label: { Label("Настройки", systemImage: "gearshape") }
                    Button { showModels = true } label: { Label("Выбрать модель", systemImage: "cpu") }
                    if let chatID = store.selectedID, let chat = store.selectedConversation, !chat.messages.isEmpty {
                        Button(role: .destructive) {
                            store.clearChat(chatID)
                        } label: {
                            Label("Очистить текущий чат", systemImage: "eraser")
                        }
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                TextField("Сообщение SzAI…", text: $draft, axis: .vertical)
                    .lineLimit(1...6)
                    .focused($composerFocused)
                    .padding(.horizontal, 15).padding(.vertical, 11)
                    .frame(minHeight: 48)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
                    .submitLabel(.send)
                    .onSubmit(sendDraft)
                Button(action: sendDraft) {
                    Image(systemName: store.isLoading ? "hourglass" : "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(LinearGradient(colors: [.white, .black], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                }
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.selectedModelID == nil || store.isLoading)
                .opacity(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }
            Text("Бесплатные модели • SzAI может ошибаться")
                .font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 6)
        .background(.regularMaterial)
    }

    private var chatDrawer: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Color.black.opacity(0.48).ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) { showChatMenu = false }
                    }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 10) {
                        SzAILogo(size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SzAI").font(.headline)
                            Text("Твои диалоги").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { withAnimation { showChatMenu = false } } label: {
                            Image(systemName: "xmark").font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.secondary).frame(width: 32, height: 32)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                    .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 20)

                    Button {
                        store.newChat()
                        withAnimation { showChatMenu = false }
                    } label: {
                        Label("Новый чат", systemImage: "square.and.pencil")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color.blue.gradient, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 14).padding(.bottom, 18)

                    Text("ИСТОРИЯ").font(.caption2.weight(.bold)).foregroundStyle(.tertiary)
                        .padding(.horizontal, 18).padding(.bottom, 8)

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Поиск по чатам", text: $chatSearch)
                            .font(.subheadline)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        if !chatSearch.isEmpty {
                            Button { chatSearch = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(11)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 13))
                    .padding(.horizontal, 12).padding(.bottom, 10)

                    ScrollView {
                        LazyVStack(spacing: 5) {
                            ForEach(visibleConversations) { chat in
                                Button {
                                    store.select(chat.id)
                                    withAnimation { showChatMenu = false }
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "bubble.left").font(.system(size: 14)).foregroundStyle(.secondary)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(chat.title).font(.subheadline.weight(.medium)).lineLimit(1).foregroundStyle(.primary)
                                            Text(chat.messages.last?.content ?? "Пустой чат")
                                                .font(.caption).lineLimit(1).foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 0)
                                        if chat.id == store.selectedID {
                                            Circle().fill(.blue).frame(width: 7, height: 7)
                                        }
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 11)
                                    .background(chat.id == store.selectedID ? Color.purple.opacity(0.13) : Color.clear, in: RoundedRectangle(cornerRadius: 14))
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        renameChatID = chat.id
                                        renameDraft = chat.title
                                        showRenameAlert = true
                                    } label: {
                                        Label("Переименовать", systemImage: "pencil")
                                    }
                                    Button {
                                        UIPasteboard.general.string = chat.messages.map {
                                            ($0.role == "user" ? "Вы" : "SzAI") + ": " + $0.content
                                        }.joined(separator: "\n\n")
                                    } label: {
                                        Label("Копировать весь чат", systemImage: "doc.on.doc")
                                    }
                                    if !chat.messages.isEmpty {
                                        Button(role: .destructive) {
                                            store.clearChat(chat.id)
                                        } label: {
                                            Label("Очистить чат", systemImage: "eraser")
                                        }
                                    }
                                    Button(role: .destructive) {
                                        store.delete(chat.id)
                                    } label: {
                                        Label("Удалить чат", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                        if visibleConversations.isEmpty {
                            Text(chatSearch.isEmpty ? "Пока нет диалогов" : "Ничего не найдено")
                                .font(.caption).foregroundStyle(.tertiary).padding(.top, 18)
                        }
                    }

                    Spacer(minLength: 10)
                    Button { showSettings = true; withAnimation { showChatMenu = false } } label: {
                        Label("Настройки", systemImage: "gearshape")
                            .font(.subheadline.weight(.medium)).foregroundStyle(.secondary).padding(14)
                    }
                    .padding(.horizontal, 8).padding(.bottom, 12)
                }
                .frame(width: min(330, geo.size.width * 0.86), height: geo.size.height)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: .black.opacity(0.28), radius: 30, x: 12)
                .transition(.move(edge: .leading))
            }
            .ignoresSafeArea()
        }
        .alert("Переименовать чат", isPresented: $showRenameAlert) {
            TextField("Название чата", text: $renameDraft)
            Button("Отмена", role: .cancel) { renameChatID = nil }
            Button("Сохранить") {
                if let id = renameChatID {
                    store.rename(id, to: renameDraft)
                }
                renameChatID = nil
            }
        }
    }

    private func sendDraft() {
        let cleaned = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !store.isLoading else { return }
        draft = ""
        composerFocused = false
        Task { await store.send(cleaned) }
    }
}

private struct IridescentBackdrop: View {
    var strength: Double = 0.15
    @State private var rotate = false
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Circle().fill(Color.purple.opacity(strength)).frame(width: geo.size.width * 0.85).blur(radius: 70)
                    .offset(x: rotate ? geo.size.width * 0.34 : -geo.size.width * 0.28, y: -geo.size.height * 0.2)
                Circle().fill(Color.blue.opacity(strength)).frame(width: geo.size.width * 0.8).blur(radius: 75)
                    .offset(x: rotate ? -geo.size.width * 0.3 : geo.size.width * 0.28, y: geo.size.height * 0.05)
                Circle().fill(Color.pink.opacity(strength * 0.8)).frame(width: geo.size.width * 0.7).blur(radius: 80)
                    .offset(x: rotate ? geo.size.width * 0.1 : -geo.size.width * 0.1, y: geo.size.height * 0.34)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { rotate = true }
            }
        }
        .allowsHitTesting(false)
    }
}

struct SzAILogo: View {
    var size: CGFloat = 40
    private var logo: UIImage? {
        guard let path = Bundle.main.path(forResource: "SzAILogo", ofType: "png") else { return nil }
        return UIImage(contentsOfFile: path)
    }
    var body: some View {
        Group {
            if let logo {
                Image(uiImage: logo).resizable().aspectRatio(contentMode: .fit)
            } else {
                Image(systemName: "S").font(.system(size: size * 0.7, weight: .bold, design: .serif))
                    .foregroundStyle(.white).frame(width: size, height: size).background(.black)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel("SzAI")
    }
}

struct MessageBubble: View {
    @EnvironmentObject private var store: ChatStore
    let message: ChatMessage
    let conversationID: UUID
    let isLastAssistantMessage: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if message.role == "user" {
                HStack {
                    Spacer(minLength: 24)
                    Text(message.content).textSelection(.enabled).font(.body)
                        .padding(.horizontal, 15).padding(.vertical, 11)
                        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .contextMenu {
                            Button {
                                UIPasteboard.general.string = message.content
                            } label: {
                                Label("Копировать сообщение", systemImage: "doc.on.doc")
                            }
                            Button(role: .destructive) {
                                store.deleteMessage(message.id, from: conversationID)
                            } label: {
                                Label("Удалить сообщение", systemImage: "trash")
                            }
                        }
                }
            } else {
                if let image = message.imageData, let uiImage = UIImage(data: image) {
                    Image(uiImage: uiImage).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).frame(maxWidth: 520)
                }
                if let name = message.modelName {
                    Text(name).font(.caption.weight(.medium)).foregroundStyle(.secondary)
                }
                Text(message.content).font(.body).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .contextMenu {
                        Button {
                            UIPasteboard.general.string = message.content
                        } label: {
                            Label("Копировать сообщение", systemImage: "doc.on.doc")
                        }
                        if isLastAssistantMessage {
                            Button {
                                Task { await store.regenerateLastResponse(in: conversationID) }
                            } label: {
                                Label("Сгенерировать ответ заново", systemImage: "arrow.clockwise")
                            }
                            .disabled(store.isLoading)
                        }
                        Button(role: .destructive) {
                            store.deleteMessage(message.id, from: conversationID)
                        } label: {
                            Label("Удалить сообщение", systemImage: "trash")
                        }
                    }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ThinkingDots: View {
    var body: some View {
        HStack(spacing: 5) {
            ThinkingDot(delay: 0)
            ThinkingDot(delay: 0.18)
            ThinkingDot(delay: 0.36)
        }
        .frame(height: 18)
        .accessibilityLabel("SzAI генерирует ответ")
    }
}

private struct ThinkingDot: View {
    let delay: Double
    @State private var animate = false

    var body: some View {
        Circle()
            .fill(Color.primary.opacity(animate ? 0.95 : 0.38))
            .frame(width: 6, height: 6)
            .offset(y: animate ? -4 : 4)
            .scaleEffect(animate ? 1.12 : 0.82)
            .animation(.easeInOut(duration: 0.52).repeatForever(autoreverses: true).delay(delay), value: animate)
            .onAppear { animate = true }
    }
}
