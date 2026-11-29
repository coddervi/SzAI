# ✦ SzAI

<p align="center">
  <strong>Your AI. Your chats. Your control.</strong><br>
  A modern iOS AI chat client with a clean, familiar chat experience.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-iOS%20%7C%20Android-111111?style=for-the-badge" alt="iOS and Android">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-orange?style=for-the-badge&logo=swift" alt="Swift">
  <img src="https://img.shields.io/badge/license-MIT-blue?style=for-the-badge" alt="License">
</p>

---

## 🎉 First Release — SzAI 1.0

SzAI **1.0 is now released!** Get the first public version from GitHub Releases.

<p align="center">
  <a href="https://github.com/coddervi/SzAI/releases/tag/1.0"><img src="https://img.shields.io/badge/Download-SzAI%201.0-6C5CE7?style=for-the-badge&logo=apple" alt="Download SzAI 1.0"></a>
</p>

**Release:** [SzAI 1.0](https://github.com/coddervi/SzAI/releases/tag/1.0) · **Platform:** iOS · **Package:** IPA

---
## 📱 Android Version

**SzAI is now available for Android as a separate port!** The Android project is maintained in its own repository and can be built into an APK with Codemagic.

<p align="center">
  <a href="https://github.com/coddervi/SzAI-Android"><img src="https://img.shields.io/badge/Android-Source%20Project-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="SzAI Android source"></a>
</p>

**Platform:** Android · **Project:** [SzAI-Android](https://github.com/coddervi/SzAI-Android) · **Package:** APK (build from source)

---
## 💬 About

**SzAI** is an iOS chat app designed for a clean, familiar AI-chat experience. Choose from available free models, keep separate conversations, and manage your chat history—all from one interface.

> Built to be simple: no clutter, just your conversations and the model you choose.

## ✨ Features

- 🤖 **Model selection** — browse and choose from supported AI models.
- 🆓 **Free model discovery** — filters the catalog to free text-chat models.
- 🗂️ **Separate chats** — each conversation has its own history and model selection.
- 🔎 **Search history** — search through chat names and message contents.
- ✏️ **Rename conversations** — give chats custom names.
- 🧹 **Clear chat** — reset a conversation without removing it.
- 🗑️ **Delete chats & messages** — remove individual chats or messages.
- 📋 **Copy** — copy messages or a full conversation.
- 🔄 **Regenerate** — retry the latest assistant response.
- 🔐 **API key storage** — save your OpenRouter key locally in iOS Keychain.
- 🌙 **Modern dark UI** — chat-focused layout with a lightweight, minimal feel.

## 🚀 Getting started

### 1. Get an OpenRouter API key

Create a key in your OpenRouter account:

👉 https://openrouter.ai/settings/keys

### 2. Install SzAI

Install the IPA you built or obtained from your project's build workflow.

### 3. Add your key in the app

Open **Settings** in SzAI, paste your OpenRouter API key, and save it. The key is stored locally in the iOS Keychain.

### 4. Start chatting

Create a chat, choose an available model, and send your first message.

## 🛠️ Build

This project is configured for an unsigned iOS build through **Codemagic**.

1. Connect the repository to Codemagic.
2. Select the `szai-ios` workflow.
3. Start a build.
4. Download the generated IPA artifact and install/sign it using your preferred sideloading method.

> Builds are unsigned unless you configure signing separately. The IPA must be signed to install on a device.

## 🔒 Privacy & API key

- Your OpenRouter key is saved on-device in **Keychain**.
- Never commit API keys, tokens, certificates, or secrets to the repository.
- API requests to AI models are handled by OpenRouter; review its policies before use.

## 🧩 Tech

- **Swift**
- **SwiftUI**
- **iOS 26+**
- **AI API integration**

## 🗺️ Roadmap

Ideas for future development:

- [ ] More chat customization
- [ ] Better model details and filtering
- [ ] UI polish and animations
- [ ] Export conversations

## 🤝 Contributing

Issues, ideas, and pull requests are welcome. Keep changes focused and be respectful.

## 📄 License

License status is not yet specified. Add a license file before treating this project as open-source under a particular license.

---

<p align="center">
  <strong>SzAI</strong> · made with care ✦
</p>
