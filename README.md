# SzAI

Native SwiftUI AI chat client for iOS 26+ using OpenRouter.

## Setup
1. Open SzAI.xcodeproj in Xcode.
2. Run on iOS 26+.
3. In the app, open Settings and paste your OpenRouter API key. It is stored locally in Keychain.
4. The model catalog refreshes from OpenRouter and filters free text-chat models.

## Features
- Multiple saved conversations, searchable sidebar
- Dynamic free model catalog from OpenRouter
- Switch model inside a chat; the entire conversation is sent as context
- Local chat history
- Markdown-ish plain text responses
- API key stored in Keychain, not bundled in source

An unsigned IPA is not currently attached; build via Xcode or the included workflow once the project scaffold is complete.
