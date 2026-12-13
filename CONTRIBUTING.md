# Contributing to Talkey

Thanks for helping. Talkey is a small macOS dictation app in beta, so keep changes focused and easy to review.

By contributing you agree that your work is released under the [MIT License](LICENSE). Please follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Before you start

- For bugs, search [existing issues](https://github.com/miteshsawant/talkey/issues) first, then open one with the bug report form.
- For a new feature or a large change, open an issue to talk it through before writing code.
- Looking for somewhere to start? Issues labelled [`good first issue`](https://github.com/miteshsawant/talkey/labels/good%20first%20issue) and [`help wanted`](https://github.com/miteshsawant/talkey/labels/help%20wanted) are open for anyone. Comment on one before you start so two people don't do the same work.
- Talkey runs fully on device. Changes that send audio or text off the Mac won't be accepted unless they are opt-in and clearly disclosed.

## Build

You need macOS 26 or later on Apple Silicon, Xcode 26 or later, and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
cd App
xcodegen
open Talkey.xcodeproj
```

The app builds ad-hoc signed with no Apple account. macOS ties Accessibility and Microphone grants to the code signature, so each ad-hoc rebuild loses them. To keep them, copy `App/Config/Local.xcconfig.example` to `App/Config/Local.xcconfig` and set `DEVELOPMENT_TEAM` to your own Team ID. That file is gitignored: never commit it or your Team ID.

Run the tests for the Swift package:

```sh
cd Packages/TalkeyKit
swift test
```

The first build resolves dependencies and can take a while. Qwen3-ASR runs on MLX, whose Metal shaders only build through Xcode's build system. For anything that touches the engines, build with `xcodebuild` as described in [docs/engine-spike.md](docs/engine-spike.md).

## Branches and pull requests

1. Fork the repo and create a branch from the default branch. Name it `<area>-<short-topic>`, for example `postprocess-spoken-commands`.
2. Make one logical change per commit, with a short imperative subject ("Add history auto-delete").
3. Add or update tests for logic in `TalkeyCore` (text post-processing, hotkeys, word error rate and similar).
4. Add a line under **Unreleased** in `CHANGELOG.md` for user-visible changes, and the README if you change how to build or use Talkey.
5. Open a pull request and fill in the template. Keep it small, and say how you tested it.

CI builds the app unsigned and runs the package tests. Please make sure both pass. CI skips pull requests that only touch Markdown, `docs/`, `design/` or `site/`, so a docs-only change shows no checks.

## Landing page

The talkey.cc landing page is a static site in `site/`. See [site/README.md](site/README.md) to preview it locally. It isn't part of the app build, and only the maintainer deploys it.

## Code style

There is no formatter config; match the surrounding code.

- Swift 6 in the app, with 4-space indentation and lines under about 100 characters.
- Logic that doesn't need UI goes in `Packages/TalkeyKit/Sources/TalkeyCore`. The app target (`App/Talkey`) holds SwiftUI and AppKit code.
- Engines sit behind the `TranscriptionEngine` protocol.
- Use `///` doc comments to explain intent, not to restate the code. Comment the non-obvious "why".
- Prefer small types and plain Swift concurrency (`actor`, `async`) over extra dependencies. Adding a package needs a good reason, and its license must be added to [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- Don't commit personal data: signing Team IDs, recordings, absolute paths or tokens.
