# volumio_soloist_connect

**Spotify Soloist Connect for Volumio 3.**

The plugin turns a Volumio player into a Spotify Connect endpoint using [Spotify Soloist](https://developer.spotify.com/documentation/soloist), with audio leaving through `pcm.volumio`.
There is no PulseAudio daemon and no PipeWire on the device.

Volumio maintains the plugin for Volumio 4. This repository builds it for Volumio 3 (Debian buster): Volumio's plugin folder, with the files a Volumio 3 player needs laid over it.

> **Best effort.** The build is offered as-is and is tested by the community. It is not in the plugin store; it is installed from the [releases page](https://github.com/foonerd/volumio_soloist_connect/releases).

> **Unofficial project.**
> Not affiliated with, endorsed by or sponsored by Spotify AB.
> See [Trademarks](#trademarks) and [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

The user documentation that ships inside the zip is [`buster/plugin/README.md`](buster/plugin/README.md).
This document is for people building or changing the build.

---

## Which repository is which

| You have | Where to go |
|---|---|
| A Volumio 4 player | The plugin store on the player: **Plugins → Music Services → Spotify Soloist Connect**. Source and support are Volumio's, in the `soloist_connect` folder of [volumio-plugins-sources-bookworm](https://github.com/volumio/volumio-plugins-sources-bookworm). |
| A Volumio 3 player | Here. |
| Another ALSA system, or a question about `libpulse.so.0` itself | [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect), the Pulse shim that lets Soloist play through ALSA. It is the same library on every system. |

---

## Install on a Volumio 3 player

Download `soloist_connect-<version>.zip` from the [releases page](https://github.com/foonerd/volumio_soloist_connect/releases), then on the player:

```
mkdir -p /home/volumio/soloist_connect
cd /home/volumio/soloist_connect
miniunzip /home/volumio/soloist_connect-<version>.zip
volumio plugin install
```

The player's helper installs the plugin's dependencies itself, as for any plugin folder.
To update, uninstall from the Volumio UI first, then install the new zip the same way.

Setup, settings and troubleshooting are in [`buster/plugin/README.md`](buster/plugin/README.md).

---

## What a build is made of

Three sources, each taken at a named point:

| Part | Where it comes from | Named in |
|---|---|---|
| The plugin | `soloist_connect/`, a copy of Volumio's plugin folder at one commit | [`UPSTREAM`](UPSTREAM) |
| The Volumio 3 files | `buster/plugin/`, whole files that replace their namesakes | this repository |
| The Pulse shim | `alsa-lib/<arch>/libpulse.so.0`, a published release of [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect) | `alsa-lib/RELEASE` |

`soloist_connect/` is never edited here. It is Volumio's folder as committed, without its `package-lock.json`, because no zip carries a lockfile. Moving to a newer version of Volumio's plugin is one commit that replaces the folder and the commit in `UPSTREAM`.

`buster/plugin/` is everything that differs on Volumio 3: the package metadata, the installer side and the user README. [`buster/README.md`](buster/README.md) lists each file and why it differs.

The controller, `index.js`, is Volumio's file unchanged. It runs on Node 14, and Volumio's own test suite is run on Node 14 here on every push.

### Versions

A version is `<Volumio's version>-buster.<n>`, for instance `0.9.11-buster.1`: the version of Volumio's plugin the build is made from, then the build number of this line. Plain version numbers are Volumio's. The startup line in the journal prints it:

```
SoloistConnect: plugin=0.9.11-buster.1 shim=0.2.13 rev=... userspace=armhf ...
```

The line trails Volumio's. A new build is made when the shim it carries changes, when a current Soloist requires it, or when a fix in Volumio's plugin matters to a Volumio 3 player. Only versions Volumio has published as stable are taken.

---

## Repository layout

| Path | What |
|---|---|
| `soloist_connect/` | Volumio's plugin folder at the commit `UPSTREAM` names. Not edited here. |
| `UPSTREAM` | The repository, path and commit `soloist_connect/` is a copy of. |
| `buster/plugin/` | The Volumio 3 files, laid over `soloist_connect/` when the zip is assembled. |
| `buster/BASE` | The commit of this repository whose `soloist_connect/` the files in `buster/plugin/` were last reconciled with. |
| `buster/README.md` | What each overlay file is for, and how reconciling works. |
| `scripts/package.sh` | Assembles the zip from the committed trees. |
| `scripts/check.sh` | The workshop pass CI runs: syntax, JSON, the version rule, the shim pin, the test suite, the drift report. |
| `scripts/shim-release.sh` | The shim pin: `pin`, `fetch`, `verify`. See [The shim pin](#the-shim-pin). |
| `scripts/release-notes.sh` | The notes of one version from `CHANGELOG.md`. |
| `.github/workflows/` | `ci.yml` on every push, `release.yml` on a `v*` tag. |
| `THIRD-PARTY-NOTICES.md` | Attribution for everything this project aggregates. |

The Soloist binary is never committed and never packaged.

---

## Building the zip

```
scripts/check.sh
scripts/package.sh
```

`scripts/package.sh` stages `soloist_connect/` as committed, lays `buster/plugin/` over it and writes `dist/soloist_connect-<version>.zip`. It works from what git holds at HEAD, not from the working tree. It refuses to build when:

- the overlay's version is not `<Volumio's version>-buster.<n>` for the version `soloist_connect/package.json` carries;
- the tree contains the words "Volumio 4" or "bookworm" anywhere, so that a Volumio 3 package never claims the other platform;
- `package.json` lacks a field Volumio's plugin tooling expects, or names an `os` other than `buster`;
- with `--shim <dir>`, the library in the tree is not the pinned shim release byte for byte.

The zip holds that tree and nothing else: no `node_modules`, no lockfile, no build metadata.

`scripts/check.sh` needs Node 14 on the path, as a Volumio 3 player has. Its last step is a report, never fatal: every file of `soloist_connect/` that has a namesake in `buster/plugin/` and has changed since `buster/BASE`. After a move to a newer version of Volumio's plugin, that list is the work to do in the overlay.

### The shim pin

The library a zip carries is a published release of the shim, taken by digest. Nothing is compiled here.

The pin is the file `RELEASE` in the zip's `alsa-lib/`: the release tag on the first line, then the digest of each of that release's archives and of each payload file. The zip's `alsa-lib/` is `soloist_connect/alsa-lib/` with `buster/plugin/alsa-lib/` laid over it, so the pin and the libraries are the ones that came with Volumio's folder until a pin is made here, and from then on the ones in the overlay.

| Verb | What |
|---|---|
| `pin <tag>` | Downloads the archives of shim release `<tag>`, checks them against its `SHA256SUMS`, unpacks them into `buster/plugin/alsa-lib/<arch>/` and writes `buster/plugin/alsa-lib/RELEASE`. |
| `fetch [dir]` | Downloads the archives the pin names into `dir` (`dist/shim`), checks them against the pin and unpacks them. `scripts/package.sh --shim dir` then refuses a zip whose payload is not that release byte for byte. |
| `verify [dir]` | The payload in `dir` against the pin, and that the `SOURCE.md` a zip carries states the pinned version. Without `dir`, the payload a zip would carry. |

Moving to a new shim is `scripts/shim-release.sh pin shim-v<version>`, then the version where the text states it: `buster/plugin/alsa-lib/SOURCE.md`, and the shim version named in `buster/plugin/package.json` and `buster/plugin/README.md`. `verify` makes a wrong `SOURCE.md` fatal, because the plugin reads the shim version for its startup line from that file.

`SHIM_RELEASE_REPO=<owner>/<repo>` reads the releases of a fork of the shim; `SHIM_RELEASE_BASE` points `pin` and `fetch` at a mirror.

### Releases

A tag `v<version>` runs `release.yml`: the check on Node 14, the shell lint, the zip with its payload compared against the pinned shim release, then a GitHub release carrying the zip, `SHA256SUMS` and the notes from `CHANGELOG.md`. The tag must name the version in `buster/plugin/package.json`, and `CHANGELOG.md` must have a section for it. The release is created as a draft and published by hand, as a pre-release.

---

## Policy

- The build is offered as-is. It is tested by the community; a report without a log cannot be acted on.
- It is not submitted to any plugin store.
- Behaviour comes from Volumio's plugin. A Volumio 3 player gets Volumio's decisions with its code. What this line owns is the install side and the packaging.
- The shim is not changed here. A shim defect is fixed in the shim's repository, released there and then pinned.

---

## Where to report problems

| Symptom | Where it belongs |
|---|---|
| Installing or running the Volumio 3 build | The forum thread for the plugin, or an issue in this repository. Say that it is the Volumio 3 build, give the Volumio version and the board, and attach `journalctl -u soloist -u volumio --no-pager` with the API key redacted. |
| The plugin on Volumio 4 | Volumio, through the `soloist_connect` folder of [volumio-plugins-sources-bookworm](https://github.com/volumio/volumio-plugins-sources-bookworm). |
| The Pulse shim (`libpulse.so.0`): playback, xruns, stop hangs, on any system | [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect/issues) |
| Soloist client bugs and crashes | [spotify/soloist issues](https://github.com/spotify/soloist/issues) (issue creation is currently restricted) |
| Soloist questions, support, feature requests | the [Spotify Developer Community](https://developer.spotify.com/community) thread linked from the Soloist docs |
| Spotify account, playback rights, Connect behaviour | Spotify support |
| Volumio core, the ALSA chain | Volumio's own trackers |

**Never post API keys, unredacted logs, crash reports or data directory contents in any public tracker.**
Spotify's documentation states this explicitly for Soloist, and it applies here too.

---

## History

The plugin was written in [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect) together with the shim, and each version from 0.9.3 to 0.9.11 was also assembled there as a Volumio 3 build. This repository carries that history. The tag `pre-split` marks the last commit that held the plugin, the Volumio 3 files and the shim together; the developer notes on the controller as it stood at 0.9.11 are in the README at that tag. The Volumio 3 zips of 0.9.3 to 0.9.11 stay on the releases of alsa_soloist_connect.

---

## Licence

MIT, Copyright (c) 2026 Just a nerd. See [LICENSE](LICENSE).

This repository aggregates third-party components and does not relicense, override or replace any of their terms.

| Component | Licence | Redistributed here |
|---|---|---|
| The Volumio 3 files and the build scripts | MIT | yes |
| Spotify Soloist Connect, the Volumio plugin | MIT | yes, `soloist_connect/` |
| The Pulse shim | MIT | yes, as `libpulse.so.0` in the package |
| Spotify Soloist | proprietary, Spotify AB | **no**, downloaded from Spotify's CDN at install time |
| glibc sideload packages | LGPL-2.1-or-later and Debian terms | no, downloaded from the Debian archive at install time |

Full detail and the Soloist redistribution position are in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

---

## Trademarks

None of these marks are owned by this project.
They are used descriptively, to identify the software this plugin works with.
No affiliation, endorsement or sponsorship is claimed or implied.

| Mark | Owner |
|---|---|
| Spotify, Spotify Connect, Spotify Soloist | Spotify AB |
| Volumio | Volumio SRL |
| Raspberry Pi | Raspberry Pi Ltd |
| Debian | Software in the Public Interest, Inc. |
| Linux | Linus Torvalds |

---

## Credits

- [wheaten](https://github.com/wheaten/) started this work.
- [nerd](https://github.com/foonerd/) took it over and carried it to the ALSA path.
- [chrisp429](https://github.com/chrisp429) made it run on Volumio 3 and tested it on a Raspberry Pi 3B+.
- Volumio maintains the plugin for Volumio 4.
