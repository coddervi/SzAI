import SwiftUI

struct ChatHomeView: View {
    @EnvironmentObject var store: ChatStore
    @State private var draft = ""
    @State private var showHistory = false
    @State private var showModels = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let chat = store.selectedConversation {
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 18) {
                                ForEach(chat.messages) { msg in
                                    MessageBubble(message: msg).id(msg.id)
                                }
                                if store.isLoading { ProgressView().padding(.vertical, 8) }
                            }.padding()
                        }
                    }
                } else {
                    ContentUnavailableView("SzAI", systemImage: "sparkles", description: Text("Создайте чат и выберите нейросеть"))
                }
                composer
            }
            .background(Color.black)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showHistory = true } label: { Image(systemName: "line.3.horizontal").foregroundStyle(.white) }
                }
                ToolbarItem(placement: .principal) {
                    Button { showModels = true } label: {
                        Text(modelTitle).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { store.newChat() } label: { Image(systemName: "square.and.pencil").foregroundStyle(.white) }
                }
            }
            .sheet(isPresented: $showHistory) { HistoryView().environmentObject(store) }
            .sheet(isPresented: $showModels) { ModelPickerView().environmentObject(store) }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .task { if store.models.isEmpty { await store.refreshModels() } }
            .alert("SzAI", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
                Button("OK") { store.errorMessage = nil }
            } message: { Text(store.errorMessage ?? "") }
        }
    }
    private var modelTitle: String {
        store.models.first(where: {$0.id == store.selectedModelID})?.name ?? "Выбрать модель"
    }
    private var composer: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button { showSettings = true } label: { Image(systemName: "plus").font(.title3).frame(width: 42, height: 42).background(Color.white.opacity(0.1), in: Circle()) }
                Button { showModels = true } label: {
                    HStack { Text(modelTitle).lineLimit(1); Image(systemName: "chevron.down") }
                        .font(.subheadline.weight(.medium)).padding(.horizontal, 14).padding(.vertical, 10).background(Color.white.opacity(0.1), in: Capsule())
                }
                Spacer()
            }
            HStack(alignment: .bottom, spacing: 10) {
                TextField("Сообщение", text: $draft, axis: .vertical).lineLimit(1...6).padding(.vertical, 10)
                Button {
                    let text = draft; draft = ""
                    Task { await store.send(text) }
                } label: {
                    Image(systemName: "arrow.up").font(.headline).foregroundStyle(.black).frame(width: 36, height: 36).background(Color.white, in: Circle())
                }.disabled(draft.isEmpty || store.selectedModelID == nil || store.isLoading)
            }
        }
        .padding(12)
        .background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 10).padding(.bottom, 8)
    }
}
struct MessageBubble: View {
    let message: ChatMessage
    var body: some View {
        VStack(alignment: message.role == "user" ? .trailing : .leading, spacing: 6) {
            if let name = message.modelName { Text(name).font(.caption).foregroundStyle(.secondary) }
            Text(message.content).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                .padding(message.role == "user" ? 12 : 0)
                .background(message.role == "user" ? Color.white.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 16))
        }.frame(maxWidth: .infinity, alignment: message.role == "user" ? .trailing : .leading)
    }
}
