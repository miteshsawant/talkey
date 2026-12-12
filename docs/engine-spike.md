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

Pick engines with `--engine parakeet|nemotron|qwen3|omnilingual` (repeatable). For a non-English test of Qwen3, add `--qwen-language Hindi` (or leave it off to auto-detect). Omnilingual is the app's Indian-language engine: `--omni-language tamil` sets its script mask (default `hindi`, `none` turns it off) and `--omni-latin` also allows English letters. To check it on dictation, record Hindi prompts with `record --prompts` and run `bench -e omnilingual -e qwen3 --qwen-language Hindi`.

## Candidate models for Indian languages (`compare`)

Omnilingual 300M 4-bit with the script mask is now the app's Indian-language engine (`omnilingual`), chosen from the results below. `compare` scores candidates outside the app, such as the 1B and 8-bit variants, using the same `NAME.wav` + `NAME.txt` folders as `bench`, and reports word error rate (WER) and character error rate (CER).
CER is the fairer score for agglutinative languages such as Tamil, where one wrong suffix fails a whole long word.

1. **Get test clips.** Downloads FLEURS dev clips (read sentences with reference transcripts, CC BY 4.0) into `recordings/fleurs/<lang>/`:
   ```sh
   scripts/fetch-fleurs.sh                     # Hindi and Tamil, 40 clips each
   scripts/fetch-fleurs.sh -n 20 bn_in mr_in   # other languages, by FLEURS code
   ```

2. **Score models:**
   ```sh
   talkey-spike compare ../../recordings/fleurs/hi_in --qwen-language Hindi \
     -m qwen3 -m omni-300m -m omni-300m-deva --out spike-results/compare-hindi.md
   ```

| Model | What it is | Download |
|---|---|---|
| `qwen3` | Qwen3-ASR 0.6B 4-bit, the current app engine. Takes `--qwen-language`. | 713 MB |
| `omni-300m`, `omni-300m-8bit` | Omnilingual ASR CTC 300M (Meta, Apache 2.0, 1,600+ languages), MLX, via speech-swift | 203 / 359 MB |
| `omni-1b`, `omni-1b-8bit` | Omnilingual ASR CTC 1B | 576 / 1,055 MB |
| `omni-300m-deva` | `omni-300m` with decoding limited to Devanagari, digits and punctuation | 203 MB |
| `omni-300m-deva-latin` | The same, plus Latin letters for English words in Hindi | 203 MB |

Omnilingual refuses audio over 40 s, so `compare` skips longer clips for every model.

### Script masking

The Omnilingual CTC models take no language hint (speech-swift ignores the `language` argument), so Hindi audio sometimes comes out partly or wholly in Urdu script, and occasionally in Gujarati. The `-deva` models fix this at decode time, in `Sources/TalkeyCore/Engines/ScriptMask.swift` (shared with the app engine):

- Per audio frame, the model's own top pick still decides whether anything is emitted. If that pick is blank or any other special piece, the frame stays silent.
- When it emits, the piece is the highest-scoring one inside the allowed scripts.

Masking the blank as well silences frames the model wrote in another script and deletes whole words. That was the first attempt, and it scored worse.

## What decides the default

- Mean WER on your 10 clips (lower is better)
- Time per clip after key release (the user waits for this)
- For Nemotron: whether live text is good enough to also be the final text, which would let one model do both jobs

## Results

### Indian languages (December 2026)

40 FLEURS dev clips per language from `scripts/fetch-fleurs.sh`, distinct sentences, Apple Silicon Mac. Tamil is 39 clips: one is over 40 s.

| Model | Hindi WER / CER | Tamil WER / CER | Speed (RTFx) |
|---|---|---|---|
| Qwen3-ASR 0.6B 4-bit, hint Hindi (Tamil: auto) | 31.5% / 15.4% | 141% / 114% (wrong language) | 15–18× |
| Omnilingual 300M 4-bit | 34.3% / 17.1% | 46.8% / 12.5% | 65× |
| **Omnilingual 300M 4-bit, Devanagari mask** | **31.4% / 11.5%** | — | 54× |
| Omnilingual 1B 4-bit | 51.3% / 26.0% | 68.2% / 19.6% | 24–27× |
| Omnilingual 1B 8-bit | 43.3% / 19.9% | 64.9% / 18.3% | 23–25× |

- Omnilingual 300M with the script mask matches Qwen3 on Hindi WER, beats it on CER, and is about 3.5× faster. It is the only candidate that works on Tamil.
- Unmasked, 300M wrote 3 of 40 Hindi clips in Urdu script. On a clip with partial drift the mask cut WER from 66.7% to 38.1%. Clips written wholly in another script come back readable but with stray digits.
- Devanagari + Latin scored the same as Devanagari only on this set, which has almost no English words.
- 1B scoring below 300M contradicts Meta's results and probably points to a problem in the MLX conversion, not the model.

Caveats: FLEURS is read news speech, not dictation, and is likely in-domain for Omnilingual. Re-run on recorded dictation (`record --prompts`) before choosing an engine.
