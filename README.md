# SideDock

SideDock is an iPhone app for installing, signing, refreshing and updating other apps with your own Apple ID, without the App Store. It needs iOS 18 or later.

It is a personal version of [SideKick](https://github.com/huzaifah1530-bot/SideKick) by huzaifah1530, which is built on [SideStore](https://github.com/SideStore/SideStore).

## Credits

- **SideKick** provides the app's screens, IPA library, GitHub update tracking and build setup. Its full commit history is kept in this repository.
- **SideStore**, with **minimuxer** and **SideSign**, provides the signing and installation engine.
- **WireGuard**, with SideStore's tunnel file and **em_proxy**, provides the on-device connection. **LocalDevVPN** also works.

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## What is different from SideKick

- Its own name, app ID (`com.sidedock.app`), link scheme (`sidedock://`) and icon, so both can be installed at once.
- Teal and silver colours.
- Apple sign-in includes the fix proposed in [SideSign pull request 17](https://github.com/SideStore/SideSign/pull/17), for error -20970. It is unofficial and identifies the app to Apple as Xcode.
- It works with WireGuard, because LocalDevVPN is no longer on the App Store.
- It looks for its own updates, and its list of Anisette servers, in this repository.
- Pushing a version tag publishes a release automatically.
- **Sign in with GitHub is switched off**, because that used SideKick's own GitHub registration. Personal access tokens still work. To switch it on, register a GitHub App and fill in `GitHubAppConfiguration` in `SideDock/Services/GitHubAccountSession.swift`.

## Install

The app on the [Releases](../../releases) page is **unsigned**. You sign it with your own Apple ID.

1. Download `SideDock.ipa`.
2. Install it with a sideloading tool such as [iLoader](https://github.com/nab138/iloader) or [Sideloadly](https://sideloadly.io), from a computer with the iPhone plugged in.
3. On the iPhone, trust your Apple ID in **Settings > General > VPN & Device Management**, and turn on **Developer Mode** in **Settings > Privacy & Security**.
4. Create a pairing file for the iPhone on the computer. iLoader can export one.
5. Install [WireGuard](https://apps.apple.com/app/wireguard/id1441195209) from the App Store and download SideStore's [tunnel file](https://github.com/SideStore/SideStore/releases/download/0.3.1/SideStore.conf). In WireGuard, tap **+**, choose **Create from file or archive**, pick the file and turn it on. (LocalDevVPN has left the App Store, but still works if you have it.)
6. Open SideDock and follow its setup.

Apps signed with a free Apple ID stop opening after 7 days unless they are refreshed. Consider using a separate Apple ID for sideloading.

## How it is built

`.github/workflows/ios-build.yml` runs on a Mac provided by GitHub. It checks out SideStore at a fixed version, applies the changes in `patches/` and `scripts/`, runs the tests, builds the app and packages it as an unsigned `.ipa`.

- **Every change to the app on `main`** produces a test build under **Actions > the run > Artifacts**.
- **Pushing a version tag** also publishes the build under **Releases**, with its matching source code.

To release a new version:

1. Change `MARKETING_VERSION` in `scripts/integrate-sidedock.py`, and the matching check in `Tests/ReleaseManifest/test_integration_patches.py`.
2. Commit and push.
3. Tag it, for example `git tag v1.0.3`, then `git push origin v1.0.3`.

## Where things are

| Path | What it is |
|---|---|
| `SideDock/` | The app's screens, services and artwork |
| `SideDock/DesignSystem/` | Colours, spacing and shared styles |
| `Vendor/SideStore` | SideStore, as a fixed-version submodule |
| `patches/`, `scripts/` | Changes applied to SideStore during the build |
| `Tests/` | Automatic checks |
| `config/` | Anisette server list read by the app |
| `docs/` | Notes on how features behave, mostly from SideKick |

For local work, clone with `git clone --recurse-submodules`. After changing the main icon, run `python scripts/generate-tinted-icons.py`.

## Licence

SideStore and minimuxer are licensed under the [GNU AGPL v3](LICENSE), so SideDock is distributed under the same terms. Anyone given a build must also be able to get its source code.

## Refresh automatically

iOS doesn't let an app create an automation for you, so this is set up once on the iPhone.

1. Leave the SideStore tunnel on in WireGuard.
2. In Apple's Shortcuts app, open **Automation** and add a **Time of Day** automation that repeats **Daily**. Pick a time when the iPhone is usually on Wi-Fi, and choose **Run Immediately**.
3. Add SideDock's **Refresh SideDock Apps** action and save.
4. To test it, tap **Refresh SideDock Apps** under SideDock in Shortcuts. The result appears in SideDock under **Settings > App Refresh**.

iOS decides how long apps may work in the background, so a refresh can sometimes fail. SideDock sends a reminder if apps are not refreshed. A second automation later in the day acts as a retry.
