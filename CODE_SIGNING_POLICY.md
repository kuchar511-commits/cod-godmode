# Code signing policy

Free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

*Status: application in preparation. Until it is approved, releases are not signed; every release page shows the SHA-256 checksum of the installer.*

## What is signed

`Steadyframe.exe`, `Steadyframe.Core.dll`, `Steadyframe.Okna.dll`, the uninstaller and `Steadyframe_Setup.exe` – built only by GitHub Actions from this repository. Bundled third-party programs (PresentMon by Intel, grpcurl by FullStory; both MIT) are downloaded from their official releases, checked by SHA-256 and left unchanged; they are not signed with this certificate.

## Roles

- Author, reviewer and approver: [kuchar511-commits](https://github.com/kuchar511-commits)

Changes from other people come only through reviewed pull requests. Every signing request is approved by hand. Multi-factor authentication is required for GitHub and SignPath.

## Privacy

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it, with these exceptions:

- Ping to 1.1.1.1 and 8.8.8.8 (network quality; no data in the packets).
- Starlink dish at 192.168.100.1 in the local network, only if the user has one.
- GitHub Releases (`api.github.com`): version check once a day; it can be turned off in Settings → About.
- “Report a problem” opens a GitHub form in the browser with diagnostics the user can read and edit; the user sends it.

There is no account, telemetry or advertising. Sessions, measurements and reports stay on the computer.

## System changes

Installed per user, without administrator rights. Changes made for the time of a game (background programs, power mode) are undone after it, also after a crash. The optional system helper and the permission to measure frames each ask for one administrator consent, are described before the prompt and can be removed in Settings. The uninstaller is in Windows Settings → Apps.
