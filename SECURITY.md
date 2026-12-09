# Security policy

Talkey is a beta. It records from your microphone, can read the front app through Accessibility to paste text, and downloads speech models from Hugging Face, so security reports are welcome.

## Reporting a vulnerability

Please report it privately through GitHub Security Advisories for this repository:

<https://github.com/miteshsawant/talkey/security/advisories/new>

If you can't use GitHub, email apps@miteshsawant.com instead.

Do not open a public issue or pull request for a vulnerability. Include what you found, the steps to reproduce it, the Talkey version (Settings > About) and your macOS version. You'll get a reply as soon as the maintainer can, usually within a few days. This is a one-person project, so there is no guaranteed response time.

## Supported versions

Only the latest release gets fixes. Talkey is in beta (0.x), and older betas aren't patched.

## Scope

In scope: the Talkey app and the code in this repository, including how it handles audio, text, history and permissions.

Out of scope: vulnerabilities in third-party packages or models (report those upstream; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)), and problems that need a machine that is already compromised.
