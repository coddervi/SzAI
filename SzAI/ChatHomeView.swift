import SwiftUI
import UIKit

private enum SzAITab: String, CaseIterable {
    case chat = "Чаты"
    case images = "Создать фото"
}

struct ChatHomeView: View {
    @EnvironmentObject var store: ChatStore
    @State private var draft = ""
    @State private var showChatMenu = false
    @State private var showModels = false
    @State private var showSettings = false
    @State private var activeTab: SzAITab = .chat
    @FocusState private var composerFocused: Bool

    private var imageModels: [AIModel] { store.models.filter { $0.canGenerateImages } }
    private var modelTitle: String {
        store.models.first(where: { $0.id == store.selectedModelID })?.name ?? "Выбрать модель"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemBackground).ignoresSafeArea()
                IridescentBackdrop(strength: activeTab == .images ? 0.24 : 0.10)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    workspaceTabs
                    if activeTab == .chat {
                        chatContent
                    } else {
                        imageCreationContent
                    }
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
                    Button {
                        if activeTab == .chat { store.newChat() }
                        else { draft = "" }
                    } label: {
                        Image(systemName: activeTab == .chat ? "square.and.pencil" : "arrow.counterclockwise")
                            .font(.system(size: 17, weight: .medium))
                            .frame(width: 42, height: 42)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .accessibilityLabel(activeTab == .chat ? "Новый чат" : "Очистить описание")
                }
            }
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .sheet(isPresented: $showModels) {
                ModelPickerView(imageOnly: activeTab == .images).environmentObject(store)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .overlay {
                if showChatMenu {
                    chatDrawer
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .task {\n                if store.selectedID == nil { store.newChat() }\n                if store.models.isEmpty { await store.refreshModels() }\n            }
            .alert("SzAI", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
                Button("OK") { store.errorMessage = nil }
            } message: { Text(store.errorMessage ?? "") }
        }
        .preferredColorScheme(.dark)
    }

    private var workspaceTabs: some View {
        HStack(spacing: 8) {
            ForEach(SzAITab.allCases, id: \.self) { tab in
                Button {
                    composerFocused = false
                    withAnimation(.snappy(duration: 0.25)) { activeTab = tab }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: tab == .chat ? "bubble.left.and.bubble.right.fill" : "sparkles")
                        Text(tab.rawValue)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(activeTab == tab ? .white : .secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background {
                        if activeTab == tab {
                            Capsule().fill(LinearGradient(colors: [.purple, .blue, .pink], startPoint: .leading, endPoint: .trailing))
                        } else {
                            Capsule().fill(.ultraThinMaterial)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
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
                                MessageBubble(message: msg).id(msg.id)
                            }
                            if store.isLoading {
                                HStack(spacing: 8) {
                                    ProgressView().controlSize(.small)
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
                    SzAILogo(size: 82)
                        .shadow(color: .purple.opacity(0.25), radius: 24)
                    Text("Чем могу помочь?")
                        .font(.system(size: 27, weight: .semibold, design: .rounded))
                    Text("Выберите бесплатную модель и начните диалог")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    modelChip
                    Spacer()
                    Spacer(minLength: 8)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var imageCreationContent: some View {
        ScrollView {
            VStack(spacing: 18) {
                Spacer(minLength: 18)
                ZStack {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            IridescentBackdrop(strength: 0.65)
                                .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                        }
                    VStack(spacing: 12) {
                        Image(systemName: "photo.artframe")
                            .font(.system(size: 48, weight: .light))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .pink)
                        Text("Создавай что угодно")
                            .font(.system(size: 23, weight: .bold, design: .rounded))
                        Text("Опиши идею — SzAI создаст изображение")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.78))
                            .multilineTextAlignment(.center)
                    }
                    .padding(28)
                }
                .frame(height: 230)
                .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Бесплатные модели для фото").font(.headline)
                        Spacer()
                        Text("\(imageModels.count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    if imageModels.isEmpty {
                        Text("Загружаем доступные модели…")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Button("Обновить список") { Task { await store.refreshModels() } }
                            .font(.subheadline.weight(.semibold))
                    } else {
                        Button { showModels = true } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "sparkles").foregroundStyle(.purple)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(imageModels.first(where: { $0.id == store.selectedModelID })?.name ?? "Выбрать модель")
                                        .font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                    Text("Только модели с бесплатной генерацией изображений")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                            }
                            .padding(14)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                Text("Генерация доступна только если выбранная модель поддерживает вывод изображений и имеет нулевую стоимость в каталоге OpenRouter.")
                    .font(.caption2).foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                Spacer(minLength: 20)
            }
            .padding(.horizontal, 16)
        }
        .scrollDismissesKeyboard(.interactively)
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
            if activeTab == .images {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles").foregroundStyle(.purple)
                    Text("Режим создания изображений").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    Spacer()
                    Button { showModels = true } label: {
                        Text(imageModels.first(where: { $0.id == store.selectedModelID })?.name ?? "Модель")
                            .font(.caption.weight(.semibold)).lineLimit(1)
                    }
                }
                .padding(.horizontal, 4)
            }
            HStack(alignment: .bottom, spacing: 10) {
                Menu {
                    Button { showSettings = true } label: { Label("Настройки", systemImage: "gearshape") }
                    Button { showModels = true } label: { Label("Выбрать модель", systemImage: "cpu") }
                    Button { activeTab = .chat } label: { Label("Обычный чат", systemImage: "bubble.left") }
                    Button { activeTab = .images } label: { Label("Создать фото", systemImage: "photo") }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                TextField(activeTab == .images ? "Опиши изображение…" : "Сообщение SzAI…", text: $draft, axis: .vertical)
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
                        .background(LinearGradient(colors: [.purple, .blue, .pink], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                }
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.selectedModelID == nil || store.isLoading || (activeTab == .images && !imageModels.contains(where: { $0.id == store.selectedModelID })))
                .opacity(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }
            Text("Бесплатные модели • SzAI может ошибаться")
                .font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.regularMaterial)
    }

    private var chatDrawer: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Color.black.opacity(0.48)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) { showChatMenu = false } }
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
                            .background(LinearGradient(colors: [.purple.opacity(0.85), .blue.opacity(0.85)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 14).padding(.bottom, 18)

                    Text("ИСТОРИЯ").font(.caption2.weight(.bold)).foregroundStyle(.tertiary)
                        .padding(.horizontal, 18).padding(.bottom, 8)
                    ScrollView {
                        LazyVStack(spacing: 5) {
                            ForEach(store.conversations) { chat in
                                Button {
                                    store.select(chat.id)
                                    activeTab = .chat
                                    withAnimation { showChatMenu = false }
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "bubble.left")
                                            .font(.system(size: 14)).foregroundStyle(.secondary)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(chat.title).font(.subheadline.weight(.medium)).lineLimit(1).foregroundStyle(.primary)
                                            Text(chat.messages.last?.content ?? "Пустой чат")
                                                .font(.caption).lineLimit(1).foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 0)
                                        if chat.id == store.selectedID {
                                            Circle().fill(.purple).frame(width: 7, height: 7)
                                        }
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 11)
                                    .background(chat.id == store.selectedID ? Color.purple.opacity(0.13) : Color.clear, in: RoundedRectangle(cornerRadius: 14))
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) { store.delete(chat.id) } label: { Label("Удалить чат", systemImage: "trash") }
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                    }
                    Spacer(minLength: 10)
                    Button { showSettings = true; withAnimation { showChatMenu = false } } label: {
                        Label("Настройки", systemImage: "gearshape")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(14)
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
    }

    private func sendDraft() {
        let cleaned = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !store.isLoading else { return }
        let generatingImage = activeTab == .images
        if generatingImage, !imageModels.contains(where: { $0.id == store.selectedModelID }) {
            showModels = true
            return
        }
        draft = ""
        composerFocused = false
        Task { await store.send(cleaned, imageMode: generatingImage) }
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
        guard let path = Bundle.main.path(forResource: "SzAIIcon", ofType: "png") else { return nil }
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
    let message: ChatMessage
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if message.role == "user" {
                HStack {
                    Spacer(minLength: 24)
                    Text(message.content).textSelection(.enabled).font(.body)
                        .padding(.horizontal, 15).padding(.vertical, 11)
                        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            } else {
                if let image = message.imageData, let uiImage = UIImage(data: image) {
                    Image(uiImage: uiImage).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).frame(maxWidth: 520)
                }
                if let name = message.modelName { Text(name).font(.caption.weight(.medium)).foregroundStyle(.secondary) }
                Text(message.content).font(.body).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
