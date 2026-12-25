# The Volumio 3 build

How the Volumio 3 (Debian buster) build of Spotify Soloist Connect is put together. Its status, the build to install and where to report are in the [README of the repository](../README.md#volumio-3).

The build is best effort. This page describes the tooling, not a schedule.

The directory is named after the OS codename, as Volumio's own repositories are.

## What a build is made of

Three sources, each taken at a named point:

| Part | Where it comes from | Named in |
|---|---|---|
| The plugin | `soloist_connect/`, a copy of the plugin's folder in Volumio's plugin sources at one commit | [`UPSTREAM`](../UPSTREAM) |
| The Volumio 3 files | `buster/plugin/`, whole files that replace their namesakes | this repository |
| The Pulse shim | `alsa-lib/<arch>/libpulse.so.0`, a published release of [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect) | `alsa-lib/RELEASE` |

`soloist_connect/` is never edited here. It is the folder as committed upstream, written for Volumio 4 on Debian bookworm, without its `package-lock.json`, because no zip carries a lockfile. Moving to another version of the plugin is one commit that replaces the folder and the commit in `UPSTREAM`.

The build changes the install side only. The controller, `index.js`, is the plugin's file unchanged, and so is its behaviour. It runs on Node 14, and the plugin's test suite is run on Node 14 on every push.

The shim is not built or changed here. A shim defect is fixed in the shim's repository, released there and then pinned.

## The Volumio 3 files

`plugin/` holds whole files that replace their namesakes in `soloist_connect/` when the zip is assembled:

| File | Why it differs |
| --- | --- |
| `package.json` | `os` is buster, `engines` are Node 14 and Volumio 3, the text names Volumio 3, the repository is this one. The version is `<plugin version>-buster.<n>`, written by hand: `scripts/check.sh` and `scripts/package.sh` refuse any other form. The changelog line is the build's own. |
| `README.md` | The user README for a Volumio 3 player. |
| `install.sh` | No apt at all. buster's apt has no patchelf, and the sideloaded sysroot already carries libatomic. |
| `setup-glibc.sh` | Sideloads patchelf into the private sysroot the same way as the glibc, because buster's apt has none. Never runs apt. |
| `download-soloist.sh`, `patch-soloist.sh`, `launch-soloist.sh` | Look for patchelf in the sysroot's bin when the system has none. |
| `alsa-lib/SOURCE.md` | The shim provenance: where the library comes from, with the build container named by Debian version number. The plugin reads the shim version for its startup line from this file. |

Everything else, `index.js` included, is the plugin's file unchanged.

Whole files, not patches: a file here is read and run as it is, and the zip can be checked against the two trees by eye.

After `scripts/shim-release.sh pin <tag>`, `plugin/alsa-lib/` also holds `RELEASE` and the three libraries of that shim release, replacing the ones that came with the plugin's folder.

## Versions

A version is `<plugin version>-buster.<n>`, for instance `0.9.11-buster.1`: the version of the plugin the build is made from, then the number of the Volumio 3 build made from it. Plain version numbers belong to the plugin itself. The startup line in the journal prints it:

```
SoloistConnect: plugin=0.9.11-buster.1 shim=0.2.13 rev=... userspace=armhf ...
```

The Volumio 3 builds of 0.9.3 to 0.9.11 were made before this repository existed. They carry the plugin's plain number and are named `soloist_connect-<version>-buster.zip`.

## Building the zip

```
scripts/check.sh
scripts/package.sh
```

`scripts/package.sh` stages `soloist_connect/` as committed, lays `buster/plugin/` over it and writes `dist/soloist_connect-<version>.zip`. It works from what git holds at HEAD, not from the working tree. It refuses to build when:

- the version in `buster/plugin/package.json` is not `<plugin version>-buster.<n>` for the version `soloist_connect/package.json` carries;
- the tree contains the words "Volumio 4" or "bookworm" anywhere, so that a Volumio 3 package never claims the other platform;
- `package.json` lacks a field Volumio's plugin tooling expects, or names an `os` other than `buster`;
- with `--shim <dir>`, the library in the tree is not the pinned shim release byte for byte.

The zip holds that tree and nothing else: no `node_modules`, no lockfile, no build metadata.

`scripts/check.sh` is the pass CI runs: syntax, JSON, the version rule, the shim pin, the test suite, the drift report. It needs Node 14 on the path, as a Volumio 3 player has. Its last step is a report, never fatal: every file of `soloist_connect/` that has a namesake in `buster/plugin/` and has changed since `buster/BASE`.

## The shim pin

The library a zip carries is a published release of the shim, taken by digest. Nothing is compiled here.

The pin is the file `RELEASE` in the zip's `alsa-lib/`: the release tag on the first line, then the digest of each of that release's archives and of each payload file. The zip's `alsa-lib/` is `soloist_connect/alsa-lib/` with `buster/plugin/alsa-lib/` laid over it, so the pin and the libraries are the ones that came with the plugin's folder until a pin is made here, and from then on the ones in the overlay.

`scripts/shim-release.sh` has three verbs:

| Verb | What |
|---|---|
| `pin <tag>` | Downloads the archives of shim release `<tag>`, checks them against its `SHA256SUMS`, unpacks them into `buster/plugin/alsa-lib/<arch>/` and writes `buster/plugin/alsa-lib/RELEASE`. |
| `fetch [dir]` | Downloads the archives the pin names into `dir` (`dist/shim`), checks them against the pin and unpacks them. `scripts/package.sh --shim dir` then refuses a zip whose payload is not that release byte for byte. |
| `verify [dir]` | The payload in `dir` against the pin, and that the `SOURCE.md` a zip carries states the pinned version. Without `dir`, the payload a zip would carry. |

Moving to another shim is `scripts/shim-release.sh pin shim-v<version>`, then the version where the text states it: `buster/plugin/alsa-lib/SOURCE.md`, and the shim version named in `buster/plugin/package.json` and `buster/plugin/README.md`. `verify` makes a wrong `SOURCE.md` fatal, because the plugin reads the shim version for its startup line from that file.

`SHIM_RELEASE_REPO=<owner>/<repo>` reads the releases of a fork of the shim; `SHIM_RELEASE_BASE` points `pin` and `fetch` at a mirror.

## Publishing a build

A tag `v<version>` runs `release.yml`: the check on Node 14, the shell lint, the zip with its payload compared against the pinned shim release, then a GitHub release carrying the zip, `SHA256SUMS` and the notes `scripts/release-notes.sh` takes from `CHANGELOG.md`. The tag must name the version in `buster/plugin/package.json`, and `CHANGELOG.md` must have a section for it. The release is created as a draft and published by hand, as a pre-release.

## Keeping it reconciled

`BASE` records the commit of this repository whose `soloist_connect/` the files in `plugin/` were last reconciled with. `scripts/check.sh` lists every namesake that has changed since, so drift is visible.

When `soloist_connect/` moves to another version of the plugin:

1. Run `scripts/check.sh` and read the drift list.
2. For each file listed, carry the change into the file here where it applies to Volumio 3, by hand.
3. Set the version in `plugin/package.json` to `<the new version>-buster.1` and write its changelog line.
4. Write the commit that replaced `soloist_connect/` into `BASE`, and commit it with the reconciled files.

Reconciling is a hand job, as it should be: the installer side is where the two platforms differ.

## What the zip may not say

`scripts/package.sh` refuses to zip a tree that contains the words "Volumio 4" or "bookworm" anywhere, so the files in `plugin/` never name the other platform.
