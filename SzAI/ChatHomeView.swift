import SwiftUI
import UIKit

struct ChatHomeView: View {
    @EnvironmentObject var store: ChatStore
    @State private var draft = ""
    @State private var showHistory = false
    @State private var showModels = false
    @State private var showSettings = false
    @State private var imageMode = false
    @FocusState private var composerFocused: Bool

    private var isCompact: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemBackground).ignoresSafeArea()
                chatContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        composer
                            .frame(maxWidth: .infinity)
                            .background(Color(uiColor: .systemBackground).ignoresSafeArea(edges: .bottom))
                    }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea(.keyboard, edges: [])
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showHistory = true } label: {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 18, weight: .medium))
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial, in: Circle())
                            .contentShape(Circle())
                    }
                    .accessibilityLabel("История чатов")
                }
                ToolbarItem(placement: .principal) {
                    Button { showModels = true } label: {
                        HStack(spacing: 6) {
                            Text("SzAI").font(.system(size: 18, weight: .semibold)).lineLimit(1)
                            Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
                        }
                        .frame(maxWidth: 220)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { store.newChat() } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 18, weight: .medium))
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial, in: Circle())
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
                    SzAILogo(size: 76)
                    Text("Чем могу помочь?")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                    Text("Выберите модель и начните диалог")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button { showModels = true } label: {
                        HStack(spacing: 6) { Image(systemName: "cpu"); Text(modelTitle).lineLimit(1); Image(systemName: "chevron.down").font(.caption2) }
                            .font(.caption.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
                    }
                    Spacer()
                    Spacer(minLength: 10)
                }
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
                Menu {
                    Button { showSettings = true } label: { Label("Настройки", systemImage: "gearshape") }
                    Button { showModels = true } label: { Label("Выбрать модель", systemImage: "cpu") }
                    Divider()
                    Button { imageMode.toggle() } label: { Label(imageMode ? "Обычный чат" : "Создать изображение", systemImage: "photo") }
                    .disabled(!store.models.contains(where: { $0.canGenerateImages }))
                } label: {
                    Image(systemName: imageMode ? "photo.fill" : "plus")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(.blue)
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .accessibilityLabel("Инструменты и настройки")

                TextField(imageMode ? "Опишите изображение" : "Сообщение SzAI", text: $draft, axis: .vertical)
                    .lineLimit(1...7)
                    .focused($composerFocused)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 11)
                    .frame(minHeight: 48)
                    .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
                    .submitLabel(.send)
                    .onSubmit(sendDraft)

                Button(action: sendDraft) {
                    Image(systemName: store.isLoading ? "stop.fill" : "arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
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
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Color(uiColor: .systemBackground))
    }

    private func sendDraft() {
        let cleaned = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !store.isLoading else { return }
        draft = ""
        composerFocused = false
        Task { await store.send(cleaned, imageMode: imageMode) }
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
                    Text(message.content)
                        .textSelection(.enabled)
                        .font(.body)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            } else {
                if let image = message.imageData, let uiImage = UIImage(data: image) {
                    Image(uiImage: uiImage).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).frame(maxWidth: 520)
                }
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
