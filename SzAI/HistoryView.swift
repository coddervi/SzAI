import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: ChatStore
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            List {
                Button { store.newChat(); dismiss() } label: { Label("Новый чат", systemImage: "square.and.pencil") }
                ForEach(store.conversations) { chat in
                    Button { store.select(chat.id); dismiss() } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(chat.title).foregroundStyle(.primary).lineLimit(1)
                            Text(chat.messages.last?.content ?? "Нет сообщений").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) { store.delete(chat.id) } label: { Label("Удалить", systemImage: "trash") }
                    }
                }
            }.navigationTitle("История")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Готово") { dismiss() } } }
        }
    }
}
