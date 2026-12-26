## Patched Fork — Dec 2026 Apple Account Sign-In Fixes

> **Standalone IPA:** [SideStore.ipa (`nightly`)](https://github.com/CandyIsaChad/SideStore/releases/download/nightly/SideStore.ipa) · **Bundled LiveContainer + SideStore:** [LiveContainer+SideStore.ipa (`nightly`)](https://github.com/CandyIsaChad/LiveContainer/releases/download/nightly/LiveContainer%2BSideStore.ipa)

This fork of `LiveContainer/SideStore` (`LiveContainerSupport` branch) fixes the December 2026 `-20970` and `-29004` Apple Account sign-in failures (confirmed working on device with LiveContainer + SideStore):

### What this fork fixes
- **Automatic `-29004` identity rotation (`SignInOperation.swift`):** retries up to 40 times when Apple returns `-29004` ("Possible environment mismatch") before 2FA/repair begins, clearing `adiPb`, `identifier`, and `AnisetteDataManager` cache between tries. (Apple started rejecting ~11/12 newly provisioned identities around Dec 21–26, 2026; verified login rotated past 19 rejections and succeeded on #20 in ~69 seconds.)
- **Rotate `identifier` on reset/retry (`Keychain.swift`, `AnisetteProvider.swift`):** `clearSignInInfo(keepAnisetteData: false)` ("Reset adi.pb") and the one-shot retry in `AnisetteProvider` now clear `Keychain.shared.identifier` as well as `adiPb`, instead of reusing the same device UUID forever.
- **Logs active `deviceID` and `routingInfo` (`AnisetteProvider.swift`):** logs `[AnisetteProvider] Using deviceID=..., rinfo=...` for easier troubleshooting.
- **Client-info sanitization & ODA fallback (`AnisetteConfigManager.swift`, `AnisetteProvider.swift`):** rewrites `<macOS;` -> `<Mac OS X;`, falls back from On-Device Anisette to remote servers on failure, retries once on fetch error with fresh state, and sets `resolvedXcodeVersion()` fallback to `27.0 (27A5218g)` (based on [SideStore#1809](https://github.com/SideStore/SideStore/pull/1809)).
- **Patched auth & provisioning dependencies:** points `Dependencies/SideSign` to [`CandyIsaChad/SideSign`](https://github.com/CandyIsaChad/SideSign) and `Package.resolved` to [`CandyIsaChad/AnisetteKit`](https://github.com/CandyIsaChad/AnisetteKit), adding the Dec 25 `-20970` app-name headers (`capp`, `X-Apple-Client-App-Name`, `X-Apple-I-Client-Bundle-Id`), Base64 V3 `identifier` encoding (`SideStore#1778`), and `isideload`-aligned provisioning/auth headers.

### Related upstream references
[SideStore#1778](https://github.com/SideStore/SideStore/issues/1778) · [SideStore#1809](https://github.com/SideStore/SideStore/pull/1809) · [AltSign#68](https://github.com/rileytestut/AltSign/pull/68) · [AltStore#1920](https://github.com/altstoreio/AltStore/pull/1920) · [Cartouche#603](https://github.com/cartouche-app/Cartouche/issues/603) · [SideInstaller v2.7.1](https://github.com/FrizzleM/SideInstaller/releases/tag/v2.7.1) · [Sank6#36](https://github.com/Sank6/iCloud-Keychain-for-Linux/issues/36)

### Build branch note
`nightly` releases on this fork are built from the `build-intel` branch (`macos-15-intel`, prebuilt `ldid` + existing `xcbeautify`) because hosted macOS arm64 runners were hitting 15-minute queue timeouts.

---

# SideStore

> SideStore is an *untethered, community driven* alternative app store for non-jailbroken iOS devices 

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg)](https://www.gnu.org/licenses/agpl-3.0)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](https://makeapullrequest.com)
[![Nightly SideStore build](https://github.com/SideStore/SideStore/actions/workflows/nightly.yml/badge.svg)](https://github.com/SideStore/SideStore/actions/workflows/nightly.yml)
[![.github/workflows/beta.yml](https://github.com/SideStore/SideStore/actions/workflows/beta.yml/badge.svg)](https://github.com/SideStore/SideStore/actions/workflows/beta.yml)
[![Discord](https://img.shields.io/discord/949183273383395328?label=Discord)](https://dis.sidestore.io)

![Alt](https://repobeats.axiom.co/api/embed/3a329ce95955690b9a9366f8d5598626a847d96c.svg "Repobeats analytics image")

SideStore is an iOS application that allows you to sideload apps onto your iOS device with just your Apple ID. SideStore resigns apps with your personal development certificate, and then uses a [specially designed VPN](https://github.com/jkcoxson/em_proxy) in order to trick iOS into installing them. SideStore will periodically "refresh" your apps in the background, to keep their normal 7-day development period from expiring.

SideStore's goal is to provide an untethered sideloading experience. It's a community driven fork of [AltStore](https://github.com/rileytestut/AltStore), and has already implemented some of the community's most-requested features.

(Contributions are welcome! 🙂)

## Requirements
- Xcode 15
- iOS 14+
- Rustup (`brew install rustup`)

Why iOS 14? Targeting such a recent version of iOS allows us to accelerate development, especially since not many developers have older devices to test on. This is corrobated by the fact that SwiftUI support is much better, allowing us to transistion to a more modern UI codebase.
## Project Overview

### SideStore
SideStore is a just regular, sandboxed iOS application. The AltStore app target contains the vast majority of SideStore's functionality, including all the logic for downloading and updating apps through SideStore. SideStore makes heavy use of standard iOS frameworks and technologies most iOS developers are familiar with.

### EM Proxy
[EM Proxy](https://github.com/jkcoxson/em_proxy) powers the defining feature of SideStore: untethered app installation. By leveraging a custom-built App Store app with additional entitlements ([LocalDevVPN](https://github.com/jkcoxson/LocalDevVPN)) to create the VPN tunnel for us, it allows SideStore to take advantage of [Jitterbug](https://github.com/osy/Jitterbug)'s loopback method without requiring a paid developer account.

### Minimuxer
[Minimuxer](https://github.com/jkcoxson/minimuxer) is a lockdown muxer that can run inside iOS’s sandbox. It replicates Apple’s usbmuxd protocol on macOS to “discover” devices to interface with LocalDevVPN on-device.

### Roxas
[Roxas](https://github.com/rileytestut/roxas) is Riley Testut's internal framework from AltStore used across many of their iOS projects, developed to simplify a variety of common tasks used in iOS development.

We're hoping to eventually eliminate our dependency on it, as it increases the amount of unnecessary Objective-C in the project.

## Contributing/Compilation Instructions

Please see [CONTRIBUTING.md](./CONTRIBUTING.md)

## Licensing

This project is licensed under the **AGPLv3 license**.
