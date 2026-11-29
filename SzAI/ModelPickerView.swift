import SwiftUI

struct ModelPickerView: View {
    @EnvironmentObject var store: ChatStore
    @Environment(\.dismiss) var dismiss
    @State private var search = ""

    private var coreMatches: Bool {
        search.isEmpty ||
        SzAICoreService.displayName.localizedCaseInsensitiveContains(search) ||
        SzAICoreService.modelID.localizedCaseInsensitiveContains(search)
    }

    private var filtered: [AIModel] {
        store.models.filter { model in
            search.isEmpty || model.name.localizedCaseInsensitiveContains(search) || model.id.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if coreMatches {
                    Section("На устройстве") {
                        Button {
                            if let id = store.selectedID {
                                store.setModel(SzAICoreService.modelID, for: id)
                            } else {
                                store.selectedModelID = SzAICoreService.modelID
                            }
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "cpu").font(.title2).foregroundStyle(.purple)
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(SzAICoreService.displayName).font(.headline)
                                        Spacer()
                                        Text("OFFLINE").font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.purple)
                                            .padding(.horizontal, 7).padding(.vertical, 4)
                                            .background(Color.purple.opacity(0.12), in: Capsule())
                                        if store.selectedModelID == SzAICoreService.modelID {
                                            Image(systemName: "checkmark").foregroundStyle(.purple)
                                        }
                                    }
                                    Text(SzAICoreService.modelDescription)
                                        .font(.caption).foregroundStyle(.secondary)
                                    Text("Создатель Sz · Qwen3 0.6B · 4-bit")
                                        .font(.caption2).foregroundStyle(.secondary)
                                    Text("Загрузка при первом запуске")
                                        .font(.caption2).foregroundStyle(.secondary)
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }.padding(.vertical, 4)
                        }.foregroundStyle(.primary)
                    }
                }
                Section("OpenRouter · Бесплатные") {
                ForEach(filtered) { model in
                    Button {
                        if let id = store.selectedID {
                            store.setModel(model.id, for: id)
                        } else {
                            store.selectedModelID = model.id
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
            }
            .overlay {
                if filtered.isEmpty && !coreMatches {
                    ContentUnavailableView(
                        "Модели не найдены",
                        systemImage: "cpu",
                        description: Text("Проверь поиск или обнови каталог OpenRouter.")
                    )
                }
            }
            .searchable(text: $search, prompt: "Поиск моделей")
             .navigationTitle("Выбор модели")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Обновить") { Task { await store.refreshModels() } }
                }
            }
            .task { if store.models.isEmpty { await store.refreshModels() } }
        }
    }
}
