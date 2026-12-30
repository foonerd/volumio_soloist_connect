# Third-party notices

This project aggregates third-party components.
It does not relicense, override or replace any of their terms.
Each component below keeps its own licence, and those terms govern that component.

The project's own code is MIT, Copyright (c) 2026 Just a nerd. See [LICENSE](LICENSE).
That includes the shipped `libpulse.so.0` under `soloist_connect/alsa-lib/`.
The Soloist ALSA shim source is in https://github.com/foonerd/alsa_soloist_connect.

---

## Redistributed in this repository and in the plugin package

### Soloist ALSA shim

- Source and releases: https://github.com/foonerd/alsa_soloist_connect
- Licence: MIT
- Where: `soloist_connect/alsa-lib/<arch>/libpulse.so.0`, the published
  release named in `soloist_connect/alsa-lib/RELEASE`

The shim is an independent implementation of the PulseAudio client symbols
Soloist looks up. No PulseAudio library code is redistributed. The shipped
`libpulse.so.0` is this project's MIT code. The PulseAudio public headers
used to build it stay in the shim repository.

---

## Not redistributed, downloaded at install time

### Spotify Soloist

- Documentation: https://developer.spotify.com/documentation/soloist
- Downloads: https://developer.spotify.com/documentation/soloist/reference/downloads-and-updates

The Soloist binary is **not** contained in this repository and **not** contained
in the plugin package.
`soloist_connect/download-soloist.sh` fetches it from Spotify's official CDN on
the device at install time, and the manual update button refetches it, then offers a reboot countdown.
This is deliberate: Spotify's documentation states that Soloist archives and
binaries must not be redistributed, and that users should be linked to the
official downloads page instead.

Soloist is proprietary Spotify software, governed by the
[Spotify Terms and Conditions of Use](https://www.spotify.com/legal/end-user-agreement/)
and by Spotify's developer terms.
Soloist bundles open-source components of its own; see
[Soloist Third-Party Licenses](https://developer.spotify.com/third-party-licenses#soloist-third-party-licenses).

Each user must generate their own Soloist API key.
Keys must not be shared or redistributed.

### glibc sideload

On Debian Bookworm the system glibc is 2.36 and Soloist requires 2.38 or newer.
`soloist_connect/setup-glibc.sh` unpacks `libc6`, `libgcc-s1`, `libstdc++6`
and `libatomic1` into a private sysroot under `/data/soloist/sysroot`.
Those packages are listed in `soloist_connect/volumio-plugin.json` with a
`snapshot.debian.org` URL for each architecture. A store package built with
the Volumio plugin SDK downloads them. They are not committed in this
repository. When a git or GitHub zip install does not carry them,
`setup-glibc.sh` fetches them from those URLs and checks the digests.
The Volumio 3 build still downloads the same packages from the
Debian archive at install time.
The system glibc is not modified.
glibc is LGPL-2.1-or-later; the other packages carry their own Debian terms.

---

## Trademarks

None of the marks below are owned by this project.
They are used descriptively, to identify the software this plugin works with.
No affiliation, endorsement or sponsorship is claimed or implied.

| Mark | Owner |
|---|---|
| Spotify, Spotify Connect, Spotify Soloist | Spotify AB |
| Volumio | Volumio SRL |
| Raspberry Pi | Raspberry Pi Ltd |
| Debian | Software in the Public Interest, Inc. |
| Linux | Linus Torvalds |

This project is an unofficial, community-built integration.
It is not affiliated with, endorsed by or sponsored by Spotify AB.
