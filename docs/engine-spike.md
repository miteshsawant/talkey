# Engine spike (milestone 1)

Goal: measure Parakeet v3, Nemotron Streaming and Qwen3-ASR on your own voice, then pick the default engine.

## Build

Qwen3-ASR runs on MLX, whose Metal shaders only build through Xcode's build system, so use `xcodebuild` rather than `swift build`:

```sh
cd Packages/TalkeyKit
xcodebuild -scheme talkey-spike -configuration Release -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath .build/xcode build
alias talkey-spike="$PWD/.build/xcode/Build/Products/Release/talkey-spike"
```

The first run downloads the models (about 0.5 GB each for Parakeet and Nemotron, about 0.7 GB for Qwen3).
The first macOS mic prompt goes to your terminal app.

## Steps

1. **Record 10 clips** of yourself reading dictation-style prompts. Each clip saves as `NN.wav` + `NN.txt`:
   ```sh
   talkey-spike record --dir recordings/spike
   ```
   Pass `--prompts my-lines.txt` to read your own lines instead (one per line). Recordings are gitignored.

2. **Score every engine** on them. Writes a Markdown table of word error rate and speed:
   ```sh
   talkey-spike bench recordings/spike
   cat spike-results/results.md
   ```

3. **Try it live.** Nemotron shows text as you talk, then each engine transcribes the same audio after you press Return:
   ```sh
   talkey-spike mic
   ```

4. **Any file:** `talkey-spike transcribe some.m4a --engine parakeet`

Pick engines with `--engine parakeet|nemotron|qwen3` (repeatable). For a non-English test of Qwen3, add `--qwen-language Hindi` (or leave it off to auto-detect).

## What decides the default

- Mean WER on your 10 clips (lower is better)
- Time per clip after key release (the user waits for this)
- For Nemotron: whether live text is good enough to also be the final text, which would let one model do both jobs

## Results

_To fill in after the run._
