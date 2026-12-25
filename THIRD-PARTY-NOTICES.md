# Third-party notices

This project aggregates third-party components.
It does not relicense, override or replace any of their terms.
Each component below keeps its own licence, and those terms govern that component.

The files of this repository outside `soloist_connect/` are MIT, Copyright (c) 2026 Just a nerd. See [LICENSE](LICENSE).

---

## Redistributed in this repository and in the plugin package

### Spotify Soloist Connect, the Volumio plugin

- Upstream: the `soloist_connect` folder of https://github.com/volumio/volumio-plugins-sources-bookworm, at the commit named in [UPSTREAM](UPSTREAM)
- Licence: MIT, Copyright (c) 2026 Just a nerd, see [`soloist_connect/LICENSE`](soloist_connect/LICENSE)
- Where: [`soloist_connect/`](soloist_connect/), unchanged

### Pulse shim

- Upstream: https://github.com/foonerd/alsa_soloist_connect, the release named in `alsa-lib/RELEASE`
- Licence: MIT, Copyright (c) 2026 Just a nerd
- Where: `alsa-lib/<arch>/libpulse.so.0` in the plugin package, as a compiled library

The shim is an independent implementation of the PulseAudio client symbols
Soloist looks up. No PulseAudio library code is redistributed. The PulseAudio
public headers it is compiled against are in the shim's repository, not here.

---

## Not redistributed, downloaded at install time

### Spotify Soloist

- Documentation: https://developer.spotify.com/documentation/soloist
- Downloads: https://developer.spotify.com/documentation/soloist/reference/downloads-and-updates

The Soloist binary is **not** contained in this repository and **not** contained
in the plugin package.
`download-soloist.sh` fetches it from Spotify's official CDN on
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

On Debian Buster the system glibc is 2.28 and Soloist requires 2.38 or newer.
`setup-glibc.sh` downloads `libc6`, `libgcc-s1`, `libstdc++6`, `libatomic1`
and `patchelf` from the official Debian archive at install time and unpacks
them into a private sysroot under `/data/soloist/sysroot`.
Nothing from Debian is redistributed in this repository.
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
