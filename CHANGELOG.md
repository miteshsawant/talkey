# Changelog

Talkey is in beta. Versions stay on 0.x until the first stable release.

## Unreleased

- Indian languages: a fourth engine, Omnilingual ASR 300M (Meta), for Hindi, Marathi, Nepali, Bengali, Assamese, Punjabi, Gujarati, Odia, Tamil, Telugu, Kannada, Malayalam and Urdu. Picking a language keeps the output in that language's script, with an option to keep English words in English letters. Dictation over 40 seconds is split at pauses.

## 0.1.0-beta.1 (build 1)

First beta, for personal use.

- Push-to-talk dictation from the menu bar. Hold Right Option (or your own key), talk, release, and the text is pasted at the cursor. Toggle mode and double-tap to lock.
- Three on-device speech models: Parakeet v3 (default), Nemotron Streaming with live text, and Qwen3-ASR for more languages.
- Recording overlay with a live waveform, Liquid Glass styling, and Reduce Transparency and Reduce Motion support.
- Custom words, replacements, filler removal and spoken commands such as "scratch that".
- Settings window with a sidebar: General, Models, Vocabulary, Post Process, History, Advanced and About.
- History with playback, retry and auto-delete, plus voice activity detection.
- Optional cleanup with Apple Intelligence, using editable prompts and its own hotkey.
