# Security Policy

## Supported versions

Security fixes are made against the latest published release and the current `main` branch. Older releases may not receive fixes.

## Reporting a vulnerability

Please report suspected vulnerabilities privately through the repository's **Security** tab using **Report a vulnerability**. Do not post exploit details, private file paths, or personal data in a public issue. If private vulnerability reporting is unavailable, contact the repository owner through GitHub and ask for a private channel.

Please include the affected MacCleanAI version, macOS version, a concise impact description, and reproduction steps that do not expose private data. A maintainer will review reports as time allows; response and fix timelines are not guaranteed.

## Security and privacy boundaries

- Scans are read-only and limited to the user cache, log, Xcode Derived Data, crash report, and Trash locations described in the README.
- Scan results remain on the Mac. The local advisor receives category totals, not file names or paths. The on-device Foundation Model is optional and depends on macOS and hardware support.
- Scanning and cleanup do not need network access. Homebrew metadata checks, upgrades, and trust changes use the network only after the user starts the relevant action. MacCleanAI has no background update check or usage telemetry.
- macOS may need a network connection to download or prepare Apple's system-provided Foundation Model. MacCleanAI uses it only when macOS reports it ready and does not send prompts to a MacCleanAI server.
- Cleanup is a separate, explicit action. Findings start unselected; selected items are moved to macOS Trash.
- MacCleanAI does not install privileged helpers or request Full Disk Access.
- Homebrew commands run only after a user action. Homebrew tap trust decisions affect code running with the user's permissions, so review the source before trusting it.

These boundaries describe the current implementation and may change in future releases. Review the source code and release notes for the version you use.
