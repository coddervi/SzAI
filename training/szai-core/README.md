# SzCore — training kit by Sz

This folder contains the first supervised fine-tuning pipeline for **SzCore**, the model project created by **Sz**.

## Training status
The current dataset is a small bootstrap set (31 examples). It is suitable for validating the pipeline and initial behavior experiments, **not** for claiming a production-quality assistant. Expand it with reviewed, original examples and keep a separate evaluation set before serious training.

## Model alignment
- Base checkpoint: `Qwen/Qwen3-0.6B`
- iOS inference target: MLX `LLMRegistry.qwen3_0_6b_4bit`
- Method: supervised fine-tuning with LoRA
- Output: LoRA adapter in `outputs/szcore-0.1`; base weights remain separate

The first trained adapter is a fine-tuned derivative of Qwen3, not a model trained from random initialization. Check the upstream model licence and its terms before redistribution.

## Requirements
Python 3.10+ and a CUDA-capable NVIDIA GPU are recommended. CPU mode is included only for tiny pipeline smoke tests and is very slow.

### Windows (PowerShell)
```powershell
cd training/szai-core
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
python train.py --max-samples 4 --epochs 1
```

### Full first experiment
```powershell
python train.py --dataset data/train.jsonl --output outputs/szcore-0.1 --epochs 3
```

For an NVIDIA GPU, install a PyTorch build compatible with the locally installed CUDA driver using the official PyTorch installation selector before installing the remaining requirements.

## Dataset format
One JSON object per line, with a `messages` array. The final message must be from the assistant. Training examples should be accurate, original, diverse, and reviewed. Do not include private conversations, credentials, or confidential information.

## Before calling a model release
1. Expand the dataset substantially.
2. Keep held-out evaluation prompts out of training.
3. Compare base Qwen3 and SzCore adapter on the same evaluation set.
4. Check factuality, refusal behavior, Russian quality, latency, and memory.
5. Export/convert the tested adapter to an MLX-compatible format before using it in the iOS app.

**No trained adapter is committed yet.** The pipeline and starter dataset are preparation work; a GPU training run still has to execute and produce actual weights.
