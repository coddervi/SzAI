# SzAI Core — first training kit

This is the initial training workspace for SzAI's own model adaptation.

## Baseline
- Base: `Qwen/Qwen2.5-1.5B-Instruct` (not a SzAI-created model yet)
- Method: supervised fine-tuning with LoRA adapters
- Output: adapter weights; the base model remains separate
- Dataset: `data/train.jsonl`

## Environment
Python 3.10+ recommended. CUDA GPU is recommended; CPU works for smoke tests but training is very slow.

```bash
python -m venv .venv
# Windows:
.venv\\Scripts\\activate
# macOS/Linux:
# source .venv/bin/activate
pip install -r requirements.txt
```

## Train
```bash
python train.py --dataset data/train.jsonl --output outputs/szai-core-0.1
```

Use `--max-samples 20` to validate the pipeline on a tiny sample before a full run.

## Dataset format
One JSON object per line, containing a `messages` list. Example:

```json
{"messages":[{"role":"system","content":"Ты SzAI — полезный русскоязычный ассистент."},{"role":"user","content":"Привет!"},{"role":"assistant","content":"Привет! Чем помочь?"}]}
```

Keep training examples original, accurate, and high quality. Avoid putting private or confidential data in the dataset.

## Important
This training kit does not train a model from scratch. It fine-tunes the base model to shape behavior. The first adapter will be called **SzAI Core 0.1**. Test it on a held-out evaluation set before using it in the iOS app.
