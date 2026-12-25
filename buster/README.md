# The Volumio 3 overlay

`soloist_connect/` is Volumio's plugin folder, written for Volumio 4 on Debian bookworm. This directory is everything that makes the Volumio 3 (Debian buster) build different. The directory is named after the OS codename, as Volumio's own repositories are. The policy, the install steps and the build are in the [README of the repository](../README.md).

## What is here

`plugin/` holds whole files that replace their namesakes in `soloist_connect/` when the zip is assembled:

| File | Why it differs |
| --- | --- |
| `package.json` | `os` is buster, `engines` are Node 14 and Volumio 3, the text names Volumio 3, the repository is this one. The version is `<Volumio's version>-buster.<n>`, written by hand: `scripts/check.sh` and `scripts/package.sh` refuse any other form. The changelog line is this line's own. |
| `README.md` | The user README for a Volumio 3 player. |
| `install.sh` | No apt at all. buster's apt has no patchelf, and the sideloaded sysroot already carries libatomic. |
| `setup-glibc.sh` | Sideloads patchelf into the private sysroot the same way as the glibc, because buster's apt has none. Never runs apt. |
| `download-soloist.sh`, `patch-soloist.sh`, `launch-soloist.sh` | Look for patchelf in the sysroot's bin when the system has none. |
| `alsa-lib/SOURCE.md` | The shim provenance: where the library comes from, with the build container named by Debian version number. The plugin reads the shim version for its startup line from this file. |

Everything else, `index.js` included, is Volumio's file unchanged.

Whole files, not patches: a file here is read and run as it is, and the zip can be checked against the two trees by eye.

After `scripts/shim-release.sh pin <tag>`, `plugin/alsa-lib/` also holds `RELEASE` and the three libraries of that shim release, replacing the ones in Volumio's folder.

## Keeping it reconciled

`BASE` records the commit of this repository whose `soloist_connect/` the files in `plugin/` were last reconciled with. `scripts/check.sh` lists every namesake that has changed since, so drift is visible.

When `soloist_connect/` moves to a newer version of Volumio's plugin:

1. Run `scripts/check.sh` and read the drift list.
2. For each file listed, carry Volumio's change into the file here where it applies to Volumio 3, by hand.
3. Set the version in `plugin/package.json` to `<the new version>-buster.1` and write its changelog line.
4. Write the commit that replaced `soloist_connect/` into `BASE`, and commit it with the reconciled files.

Reconciling is a hand job, as it should be: the installer side is where the two platforms differ.

## What the zip may not say

`scripts/package.sh` refuses to zip a tree that contains the words "Volumio 4" or "bookworm" anywhere, so the files here never name the other platform.
