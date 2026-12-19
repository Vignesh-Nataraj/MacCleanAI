# MacCleanAI

MacCleanAI is an open source macOS maintenance app for reviewing local cleanup opportunities, checking Homebrew updates, and getting practical maintenance guidance. It is an independent project and is not affiliated with or endorsed by MacPaw or the makers of CleanMyMac.

## Features

- Scan user caches, logs, Xcode Derived Data, crash reports, and Trash, then review findings before cleanup. Selected items are moved to macOS Trash.
- Find installed apps in /Applications and ~/Applications.
- Check Homebrew formulae and casks for updates, review selections, and ask Homebrew to upgrade only after confirmation.
- Review Homebrew tap trust and remove a confirmed unavailable tap. MacCleanAI never automatically trusts a tap or bypasses Homebrew's trust checks.
- Get local maintenance guidance. On supported Macs, Ask MacCleanAI can use Apple's on-device Foundation Model; only scan category totals are provided to the model.
- Review storage, privacy, performance, and clutter guidance.

MacCleanAI does not require a paid AI subscription. Its local advisor works without Apple Intelligence. The on-device model requires macOS 26 or later, compatible Apple Intelligence hardware, and an available system model.

## Requirements

- macOS 14 or later
- Apple Silicon or Intel Mac
- Xcode 15 or later to build from source
- Homebrew installed separately to use the Homebrew updater

## Install with Homebrew

The Homebrew Cask is maintained in this repository. Once a tagged release is published, add this repository as a tap and install the app:

```sh
brew tap Vignesh-Nataraj/maccleanai https://github.com/Vignesh-Nataraj/MacCleanAI
brew trust --cask Vignesh-Nataraj/maccleanai/maccleanai
brew install --cask Vignesh-Nataraj/maccleanai/maccleanai
```

The trust command is needed on Homebrew versions that require explicit trust for third-party taps. It trusts only this cask, not every current or future package in the tap.

The release build is currently unsigned and not notarized. On first launch, macOS may block it. In Finder, Control-click MacCleanAI.app, choose Open, then confirm. Review the source and release before installing. A signed and notarized release may be provided in a future version.

To update:

```sh
brew update
brew upgrade --cask maccleanai
```

To uninstall:

```sh
brew uninstall --cask maccleanai
brew untap Vignesh-Nataraj/maccleanai
```

## Build from source

Open MacCleanAI.xcodeproj in Xcode and run the MacCleanAI scheme, or build from Terminal:

```sh
xcodebuild -project MacCleanAI.xcodeproj -scheme MacCleanAI -configuration Debug build
```

Create a launchable app bundle:

```sh
./Scripts/package-app.sh /tmp/MacCleanAI.app
open /tmp/MacCleanAI.app
```

Package.swift is also provided for Swift Package Manager builds.

## Privacy and safety

Scans read only the locations listed above. Cleanup is separate from scanning and moves the selected items to Trash. Review paths and sizes before cleaning. The app does not install privileged helpers or request Full Disk Access.

Homebrew checks and upgrades run only when you request them. Upgrades can download or compile software and use network, CPU, and battery. Homebrew tap code runs with your user permissions; trust third-party sources only when you understand and trust their maintainers.

AI prompts and scan summaries are processed locally. The app does not send them to MacCleanAI servers.

## Contributing

Bug reports, fixes, and documentation improvements are welcome. Please include your macOS version, Mac model, and steps to reproduce. Never include private file names, paths, or logs in a public issue.

## License

MacCleanAI is released under the MIT License. See LICENSE.
