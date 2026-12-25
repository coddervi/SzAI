import AVFoundation
import Combine
import Foundation
import Speech

enum DarkVoiceGender: String, CaseIterable, Identifiable {
    case male
    case female

    var id: String { rawValue }
    var title: String { self == .male ? "Мужской" : "Женский" }
    static let storageKey = "szai.dark.voiceGender"

    static var saved: DarkVoiceGender {
        let stored = UserDefaults.standard.string(forKey: storageKey) ?? UserDefaults.standard.string(forKey: "szai.xray.voiceGender")
        return DarkVoiceGender(rawValue: stored ?? "") ?? .female
    }

    var speechGender: AVSpeechSynthesisVoiceGender {
        self == .male ? .male : .female
    }
}

@MainActor
final class DarkVoiceService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var transcript = ""
    @Published var status = "Готов к разговору"
    @Published var isListening = false
    @Published var isSpeaking = false
    @Published var gender: DarkVoiceGender = DarkVoiceGender.saved {
        didSet {
            UserDefaults.standard.set(gender.rawValue, forKey: DarkVoiceGender.storageKey)
        }
    }

    private let assistantName: String
    private let audioEngine = AVAudioEngine()
    private let synthesizer = AVSpeechSynthesizer()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "ru-RU"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    init(assistantName: String = "Dark") {
        self.assistantName = assistantName
        super.init()
        synthesizer.delegate = self
    }

    func startListening() async {
        guard !isListening else { return }
        guard let speechRecognizer, speechRecognizer.isAvailable else {
            status = "Распознавание речи сейчас недоступно"
            return
        }

        let speechAuthorized: Bool = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { state in
                continuation.resume(returning: state == .authorized)
            }
        }
        guard speechAuthorized else {
            status = "Разрешите распознавание речи в настройках iPhone"
            return
        }

        let microphoneAuthorized: Bool = await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        guard microphoneAuthorized else {
            status = "\(assistantName) нужен доступ к микрофону"
            return
        }

        do {
            recognitionTask?.cancel()
            recognitionTask = nil
            transcript = ""

            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.taskHint = .dictation
            recognitionRequest = request

            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
            }

            audioEngine.prepare()
            try audioEngine.start()
            isListening = true
            status = "Слушаю… говорите"

            recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let result {
                        self.transcript = result.bestTranscription.formattedString
                        if result.isFinal {
                            self.stopAudioCapture()
                            self.status = self.transcript.isEmpty ? "Не удалось распознать речь" : "Речь распознана"
                        }
                    }
                    if error != nil {
                        self.stopAudioCapture()
                        if self.transcript.isEmpty {
                            self.status = "Не удалось распознать речь. Попробуйте ещё раз."
                        }
                    }
                }
            }
        } catch {
            stopAudioCapture()
            status = "Не удалось включить микрофон: \(error.localizedDescription)"
        }
    }

    func stopListening() {
        guard isListening else { return }
        stopAudioCapture()
        status = transcript.isEmpty ? "Ничего не распознано" : "Речь распознана"
    }

    private func stopAudioCapture() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func speak(_ text: String) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        synthesizer.stopSpeaking(at: .immediate)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            status = "Не удалось включить озвучивание: \(error.localizedDescription)"
            return
        }

        let utterance = AVSpeechUtterance(string: cleaned)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate

        let russianVoices = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.lowercased().hasPrefix("ru")
        }
        if let preferred = russianVoices.first(where: { $0.gender == gender.speechGender }) {
            utterance.voice = preferred
            status = "\(assistantName) отвечает голосом: \(gender.title.lowercased())"
        } else {
            utterance.voice = AVSpeechSynthesisVoice(language: "ru-RU")
            status = "Голос «\(gender.title.lowercased())» не найден в голосах iOS — используется системный русский голос"
        }

        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        status = "Озвучивание остановлено"
    }

    func clearTranscript() {
        transcript = ""
        status = "Готов к разговору"
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        status = "Готов к разговору"
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
}
