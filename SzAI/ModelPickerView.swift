import SwiftUI

struct ModelPickerView: View {
    @EnvironmentObject var store: ChatStore
    @Environment(\.dismiss) var dismiss
    @State private var search = ""
    var filtered: [AIModel] {
        store.models.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.id.localizedCaseInsensitiveContains(search) }
    }
    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { model in
                    Button {
                        store.selectedModelID = model.id
                        if let id = store.selectedID, let i = store.conversations.firstIndex(where: {$0.id == id}) { store.conversations[i].modelID = model.id }
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(model.name).font(.headline)
                                Spacer()
                                if model.id == store.selectedModelID { Image(systemName: "checkmark").foregroundStyle(.purple) }
                            }
                            Text(model.id).font(.caption).foregroundStyle(.secondary)
                            if let desc = model.description, !desc.isEmpty { Text(desc).font(.caption2).foregroundStyle(.secondary).lineLimit(2) }
                        }.padding(.vertical, 3)
                    }.foregroundStyle(.primary)
                }
            }.searchable(text: $search, prompt: "Поиск моделей")
                .navigationTitle("Бесплатные модели (\(store.models.count))")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { Button("Обновить") { Task { await store.refreshModels() } }
                    }
                }
                .task { if store.models.isEmpty { await store.refreshModels() } }
        }
    }
}
