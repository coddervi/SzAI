import SwiftUI

struct ModelPickerView: View {
    @EnvironmentObject var store: ChatStore
    @Environment(\.dismiss) var dismiss
    @State private var search = ""
    var imageOnly: Bool = false

    private var filtered: [AIModel] {
        store.models.filter { model in
            (!imageOnly || model.canGenerateImages) &&
            (search.isEmpty || model.name.localizedCaseInsensitiveContains(search) || model.id.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { model in
                    Button {
                        store.selectedModelID = model.id
                        if let id = store.selectedID, let i = store.conversations.firstIndex(where: { $0.id == id }) {
                            store.conversations[i].modelID = model.id
                        }
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(model.name).font(.headline)
                                Spacer()
                                Text("FREE").font(.system(size: 9, weight: .bold)).foregroundStyle(.green)
                                    .padding(.horizontal, 7).padding(.vertical, 4)
                                    .background(Color.green.opacity(0.12), in: Capsule())
                                if model.id == store.selectedModelID { Image(systemName: "checkmark").foregroundStyle(.purple) }
                            }
                            Text(model.id).font(.caption).foregroundStyle(.secondary)
                            if let desc = model.description, !desc.isEmpty {
                                Text(desc).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                    .foregroundStyle(.primary)
                }
            }
            .overlay {
                if filtered.isEmpty {
                    ContentUnavailableView(
                        imageOnly ? "Нет бесплатных моделей для фото" : "Модели не найдены",
                        systemImage: "cpu",
                        description: Text("Обнови каталог OpenRouter и попробуй снова.")
                    )
                }
            }
            .searchable(text: $search, prompt: "Поиск моделей")
            .navigationTitle(imageOnly ? "Бесплатные модели фото (\(filtered.count))" : "Бесплатные модели (\(filtered.count))")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Обновить") { Task { await store.refreshModels() } }
                }
            }
            .task { if store.models.isEmpty { await store.refreshModels() } }
        }
    }
}
