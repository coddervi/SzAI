import SwiftUI

struct DarkView: View {
    @EnvironmentObject private var store: ChatStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var voice = XRAYVoiceService(assistantName: "Dark")
    @State private var showModels = false
    @State private var isSending = false
    @State private var answer = ""

    private var selectedModelTitle: String {
        if store.selectedModelID == SzAICoreService.modelID {
            return SzAICoreService.displayName
        }
        return store.models.first(where: { $0.id == store.selectedModelID })?.name ?? "Выбрать модель"
    }

    private var hasTranscript: Bool {
        !voice.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                RadialGradient(
                    colors: [Color.blue.opacity(0.30), Color.purple.opacity(0.17), .clear],
                    center: .center,
                    startRadius: 20,
                    endRadius: 430
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    Spacer(minLength: 18)

                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(voice.isListening ? 0.22 : 0.12))
                            .frame(width: 248, height: 248)
                            .blur(radius: voice.isListening || voice.isSpeaking ? 28 : 18)
                            .scaleEffect(voice.isListening || voice.isSpeaking ? 1.12 : 0.92)
                        Circle()
                            .stroke(
                                LinearGradient(colors: [.cyan.opacity(0.8), .blue.opacity(0.35), .purple.opacity(0.75)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 1.5
                            )
                            .frame(width: 210, height: 210)
                        Circle()
                            .fill(
                                LinearGradient(colors: [Color(red: 0.20, green: 0.58, blue: 1), Color(red: 0.42, green: 0.22, blue: 0.88)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .frame(width: 164, height: 164)
                            .overlay {
                                Image(systemName: voice.isListening ? "waveform" : (voice.isSpeaking ? "speaker.wave.2.fill" : "sparkles"))
                                    .font(.system(size: 48, weight: .light))
                                    .foregroundStyle(.white)
                            }
                            .shadow(color: .blue.opacity(0.35), radius: 32, y: 8)
                    }
                    .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: voice.isListening || voice.isSpeaking)

                    Text("Dark")
                        .font(.system(size: 31, weight: .bold, design: .rounded))
                        .tracking(5)
                        .padding(.top, 24)
                    Text("Голосовой ИИ-ассистент SzAI")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.top, 5)

                    Text(voice.status)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(voice.isListening ? .cyan : .secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 18)
                        .padding(.horizontal, 24)

                    Spacer(minLength: 22)

                    voiceSettings
                    modelSelector

                    if !voice.transcript.isEmpty || !answer.isEmpty {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 12) {
                                if !voice.transcript.isEmpty {
                                    responseCard(title: "Вы сказали", text: voice.transcript, icon: "mic")
                                }
                                if !answer.isEmpty {
                                    responseCard(title: "Ответ Dark", text: answer, icon: "sparkles")
                                }
                            }
                        }
                        .frame(maxHeight: 190)
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                    }

                    controls
                        .padding(.horizontal, 22)
                        .padding(.top, 18)
                        .padding(.bottom, 22)
                }
                .padding(.horizontal, 18)
            }
            .foregroundStyle(.white)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showModels) {
                ModelPickerView()
                    .environmentObject(store)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .task {
                if store.selectedID == nil { store.newChat() }
                if store.models.isEmpty { await store.refreshModels() }
            }
            .onDisappear {
                voice.stopListening()
                voice.stopSpeaking()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active {
                    voice.stopListening()
                    voice.stopSpeaking()
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: Circle())
            }
            Spacer()
            Text("DARK • SZAI ASSISTANT")
                .font(.system(size: 10, weight: .bold))
                .tracking(2.2)
                .foregroundStyle(.cyan.opacity(0.9))
            Spacer()
            Image(systemName: "waveform")
                .font(.system(size: 17, weight: .medium))
                .frame(width: 42, height: 42)
                .foregroundStyle(.cyan)
        }
        .padding(.top, 8)
    }

    private var voiceSettings: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ГОЛОС Dark")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.7)
                .foregroundStyle(.secondary)

            Picker("Голос Dark", selection: $voice.gender) {
                ForEach(XRAYVoiceGender.allCases) { gender in
                    Text(gender.title).tag(gender)
                }
            }
            .pickerStyle(.segmented)
            .tint(.blue)

            Text("Выбор сохраняется. Наличие нужного русского тембра зависит от голосов, установленных в iOS.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 4)
    }

    private var modelSelector: some View {
        Button { showModels = true } label: {
            HStack(spacing: 9) {
                Image(systemName: "cpu")
                    .foregroundStyle(.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("МОДЕЛЬ")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(.secondary)
                    Text(selectedModelTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer()
                Text("Изменить")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.cyan)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
        .padding(.top, 10)
    }

    private var controls: some View {
        VStack(spacing: 13) {
            HStack(spacing: 14) {
                Button {
                    if voice.isListening {
                        voice.stopListening()
                    } else {
                        Task { await voice.startListening() }
                    }
                } label: {
                    Image(systemName: voice.isListening ? "stop.fill" : "mic.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 74, height: 74)
                        .background(
                            LinearGradient(
                                colors: voice.isListening ? [.red, .orange] : [.blue, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: Circle()
                        )
                        .shadow(color: .blue.opacity(0.28), radius: 20, y: 7)
                }
                .accessibilityLabel(voice.isListening ? "Остановить запись" : "Начать запись")

                Button {
                    sendPrompt()
                } label: {
                    HStack(spacing: 8) {
                        if isSending {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "paperplane.fill")
                        }
                        Text(isSending ? "Думает…" : "Отправить")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(Color.white.opacity(hasTranscript && !isSending ? 0.17 : 0.07), in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                }
                .disabled(!hasTranscript || isSending || store.selectedModelID == nil)
                .opacity(hasTranscript && !isSending && store.selectedModelID != nil ? 1 : 0.45)
            }

            HStack {
                Button {
                    voice.clearTranscript()
                    answer = ""
                } label: {
                    Label("Очистить", systemImage: "xmark.circle")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if voice.isSpeaking {
                    Button {
                        voice.stopSpeaking()
                    } label: {
                        Label("Остановить голос", systemImage: "speaker.slash")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.cyan)
                    }
                }
            }
            .padding(.horizontal, 8)
        }
    }

    private func responseCard(title: String, text: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.cyan)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.92))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(13)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    private func sendPrompt() {
        guard hasTranscript, !isSending else { return }
        guard store.selectedModelID != nil else {
            voice.status = "Сначала выберите модель"
            showModels = true
            return
        }

        let prompt = voice.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        let previousCount = store.selectedConversation?.messages.count ?? 0
        isSending = true
        answer = ""
        store.errorMessage = nil

        Task {
            await store.send(prompt)
            isSending = false

            guard let conversation = store.selectedConversation,
                  conversation.messages.count > previousCount,
                  let lastMessage = conversation.messages.last,
                  lastMessage.role == "assistant" else {
                voice.status = store.errorMessage ?? "Не удалось получить ответ от модели"
                return
            }

            answer = lastMessage.content
            voice.speak(lastMessage.content)
        }
    }
}
