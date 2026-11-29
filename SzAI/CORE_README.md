# SzCore (iOS) — by Sz

On-device inference engine for the SzAI iOS app.

## Current implementation
- MLX Swift runtime with Hugging Face model/tokenizer integration.
- Model picker entry: `SzCore`.
- Local inference route in `ChatStore`; OpenRouter is bypassed when Core is selected.
- Initial model: `LLMRegistry.qwen3_0_6b_4bit` (Qwen3 0.6B, 4-bit).
- Model is downloaded on first use and cached by the model hub integration; subsequent launches reuse the local cache.
- Chat history remains in the app's existing local conversation store.

## Important status
The first Core runtime uses a public pretrained Qwen checkpoint as a compact baseline. It is **not yet a SzCore-trained checkpoint**. The repository's `training/szai-core` folder contains the starter LoRA fine-tuning pipeline and dataset. Once we have trained and evaluated a real adapter, we will export/merge it and point this runtime at the SzAI checkpoint.

## Device requirements
MLX runs on Apple silicon. The first model download requires an internet connection and enough free storage. After the weights are cached, text generation runs locally and does not require an OpenRouter key or network connection.

## Build dependencies
- mlx-swift-lm
- mlx-swift
- swift-huggingface
- swift-transformers

The project uses the MLX Hugging Face convenience macros for model and tokenizer loading.
