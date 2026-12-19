# MacCleanAI

MacCleanAI is an open source macOS maintenance app for reviewing cleanup opportunities, checking Homebrew updates, and getting practical maintenance guidance. It is independent and is not affiliated with or endorsed by MacPaw or the makers of CleanMyMac.

**[Visit the MacCleanAI website](https://vignesh-nataraj.github.io/MacCleanAI/)** for an overview of the app, features, privacy notes, and installation options.

## Install MacCleanAI

Install the ready-to-use app from the official GitHub release. The steps below do not require Terminal.

### Download and install

1. Open the [latest MacCleanAI release](https://github.com/Vignesh-Nataraj/MacCleanAI/releases/latest).
2. In the **Assets** section, download **MacCleanAI.dmg**. Choose the `.dmg` file, not either of the **Source code** downloads.
3. Open Finder, select **Downloads**, and double-click **MacCleanAI.dmg**. A Finder window for MacCleanAI will open.
4. In that window, drag the **MacCleanAI** app onto the **Applications** folder (or its shortcut). Wait for the copy to finish.
5. In Finder’s sidebar, click the eject button next to **MacCleanAI** to close the disk image. The app is now installed in **Applications**; ejecting the disk image does not remove it.
6. Open **Applications**, then double-click **MacCleanAI**.

### If macOS asks whether you’re sure

The current release is not signed or notarized, so macOS may show a warning the first time you open it. Only continue if you downloaded the disk image from the official [MacCleanAI GitHub releases](https://github.com/Vignesh-Nataraj/MacCleanAI/releases/latest).

1. Open **Applications** in Finder.
2. Control-click **MacCleanAI** (or right-click it), then choose **Open**.
3. When macOS asks again, choose **Open**.

You only need to do this the first time. If you see a different warning, stop and check that the app came from the official release page before opening it.

### What you need

- A Mac running macOS 14 or later, with Apple silicon or an Intel processor.
- Homebrew is not needed to install the DMG. It is only needed for the Homebrew install option or MacCleanAI’s Homebrew updater feature.

<!-- release-signing-status:start -->
**Gatekeeper status:** Release `v0.1.2` is not signed or notarized yet. If macOS blocks it, Control-click `MacCleanAI.app` in Finder, choose **Open**, and confirm. This is a manual approval on that Mac. The release workflow can sign and notarize future builds after the maintainer configures the Apple Developer credentials below.
<!-- release-signing-status:end -->

## Install with Homebrew

Homebrew is an alternative install and update path. On current Homebrew versions, explicitly trust the individual cask before installing it:

```sh
brew tap Vignesh-Nataraj/maccleanai https://github.com/Vignesh-Nataraj/MacCleanAI
brew trust --cask Vignesh-Nataraj/maccleanai/maccleanai
brew install --cask Vignesh-Nataraj/maccleanai/maccleanai
```

This trusts only the MacCleanAI cask in this third-party tap. Homebrew tap trust and macOS Gatekeeper are separate checks: an unsigned app may still need approval from macOS on first launch.

To update and uninstall:

```sh
brew update
brew upgrade --cask maccleanai
brew uninstall --cask maccleanai
```

## Requirements

- macOS 14 or later
- Apple Silicon or Intel Mac
- Homebrew is needed only for the Homebrew install or updater feature

Ask MacCleanAI has a local advisor and does not require a paid AI subscription. Apple's on-device Foundation Model requires macOS 26 or later, compatible Apple Intelligence hardware, and an available system model. If macOS is still preparing that model, the local advisor remains available; macOS may need internet to download or prepare its model.

## Features

- Scan user caches, logs, Xcode Derived Data, crash reports, and Trash. Findings start unselected and include a path, size estimate, and category-specific review note; you choose each item before moving it to macOS Trash.
- Distinguish estimated sizes from reclaimed storage: moving an item to Trash does not free disk space until you empty Trash in Finder.
- Find installed apps in `/Applications` and `~/Applications`.
- Check Homebrew formulae and casks for updates, review selections, and run upgrades only after confirmation.
- Review Homebrew tap trust and remove a confirmed unavailable tap. MacCleanAI never automatically trusts a tap or bypasses Homebrew trust checks.
- Get local maintenance guidance. On supported Macs, Ask MacCleanAI can use Apple's on-device Foundation Model; it receives scan category totals rather than file paths or names.
- Open macOS Activity Monitor for live performance details instead of claiming to force-free memory or speed up the Mac.
- Review app bundles and send a selected app to Trash without removing related support files.

## For contributors: build from source

End users do not need these tools. To build the source, use Xcode 26 or later and macOS 14 or later:

```sh
xcodebuild -project MacCleanAI.xcodeproj -scheme MacCleanAI -configuration Debug build
```

Create a launchable app bundle:

```sh
./Scripts/package-app.sh /tmp/MacCleanAI.app
open /tmp/MacCleanAI.app
```

`Package.swift` is also provided for Swift Package Manager builds.

## For maintainers: enable signed and notarized releases

Release `v0.1.2` is unsigned because Developer ID Application and notarization credentials are not configured in GitHub Actions. Apple issues Developer ID certificates to members of the Apple Developer Program or Apple Developer Enterprise Program. A DMG makes installation easier, but signing and notarization are what let Gatekeeper recognize and verify a release distributed outside the App Store.

The GitHub Actions release workflow automatically signs the app, submits it to Apple's notary service, staples the tickets, and packages both a ZIP and DMG when all of these repository Actions secrets are configured:

- `DEVELOPER_ID_APPLICATION_P12_BASE64` — base64 encoded Developer ID Application certificate exported as `.p12`
- `DEVELOPER_ID_APPLICATION_P12_PASSWORD` — password used when exporting the `.p12`
- `DEVELOPER_ID_APPLICATION_IDENTITY` — certificate identity shown by Keychain Access (including the Team ID)
- `APPLE_NOTARY_KEY_BASE64` — base64 encoded App Store Connect API `.p8` key authorized for notarization
- `APPLE_NOTARY_KEY_ID` — API key ID
- `APPLE_NOTARY_ISSUER_ID` — issuer ID

Add these under the repository's **Settings → Secrets and variables → Actions**. Keep the certificate and API private key private; never commit them to the repository. After adding them, publish a new `v*` tag to create a signed release. The workflow updates the Homebrew cask version and SHA-256 checksum from the resulting ZIP.

Apple's guides: [Developer ID certificates](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) and [notarizing macOS software](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## Privacy and safety

Scans read only the locations listed above. Cleanup is separate from scanning; nothing is selected automatically, and selected items are moved to Trash. Review paths, sizes, and item-specific notes before choosing what to remove. The app does not install privileged helpers or request Full Disk Access.

Scanning, reviewing findings, and moving selected items to Trash work offline. MacCleanAI does not run background scans, make background network checks, or send usage telemetry.

Homebrew checks, upgrades, and trust changes run only when you request them. Checking refreshes Homebrew metadata over the network. Upgrades can download or compile software and use network, CPU, and battery. Homebrew tap code runs with your user permissions; trust third-party sources only when you understand and trust their maintainers.

The built-in AI advisor is local. When Apple's Foundation Model is available, it runs on-device and receives scan category totals, not file names or paths. MacCleanAI does not check for its own updates in the background; use the release page when you want to check for a new version. AI prompts and scan summaries are not sent to MacCleanAI servers.

Read the [Security Policy](SECURITY.md) for vulnerability reporting and the app's current security boundaries.

## Contributing

Bug reports, fixes, and documentation improvements are welcome. Please include your macOS version, Mac model, and steps to reproduce. Never include private file names, paths, or logs in a public issue.

## License

MacCleanAI is released under the MIT License. See [LICENSE](LICENSE).
