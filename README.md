# volumio_soloist_connect

**Spotify Soloist Connect, the Volumio plugin: where it came from, where it lives now, and a build for Volumio 3.**

Spotify Soloist Connect turns a Volumio player into a Spotify Connect endpoint using [Spotify Soloist](https://developer.spotify.com/documentation/soloist), with audio leaving through `pcm.volumio`.
There is no PulseAudio daemon and no PipeWire on the device.

The plugin began as a community project. Since 23 December 2026 it is maintained by Volumio, and since 24 December 2026 it is the Spotify plugin Volumio recommends.
This repository keeps the plugin's history up to that point, and one thing that is not Volumio's: a best effort build for Volumio 3.

> **Looking for the plugin?** On a Volumio 4 player it is in the plugin store: **Plugins → Music Services → Spotify Soloist Connect**. Nothing in this repository is needed for that.

> **Unofficial project.**
> Not affiliated with, endorsed by or sponsored by Spotify AB.
> See [Trademarks](#trademarks) and [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

---

## History

[wheaten](https://github.com/wheaten/) started the work. [nerd](https://github.com/foonerd/) took it over and carried it to the ALSA path: the plugin, and with it the Pulse shim that lets Soloist play without PulseAudio. The two were developed together in [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect).

| Date | What |
|---|---|
| 17 August 2026 | First working builds, on Raspberry Pi 4, Raspberry Pi 5 and x86. |
| 25 August 2026 | 0.8.0, the first beta, enters Volumio's plugin sources. |
| 18 September 2026 | 0.9.0 is promoted to stable. |
| 4 November 2026 | 0.9.3 is the first version also assembled for Volumio 3. |
| 24 November 2026 | 0.9.11 goes to the plugin store. It is the last version written in the community project. |
| 23 December 2026 | 0.9.12 is the first version by Volumio, in [its plugin sources](https://github.com/volumio/volumio-plugins-sources-bookworm). Volumio maintains the plugin from this version on. |
| 24 December 2026 | Volumio announces the plugin as [the recommended Spotify plugin for Volumio](https://community.volumio.com/t/spotify-on-volumio-soloist-is-now-the-recommended-plugin/78369). Its version that day is 0.9.15. |
| 25 December 2026 | This repository is split from alsa_soloist_connect, which continues as the home of the Pulse shim alone. |

What is kept here:

- Every commit of the plugin up to the split, and the tags `v0.9.3` to `v0.9.11`.
- [`CHANGELOG.md`](CHANGELOG.md): every version from the first builds to 0.9.11.
- The tag `pre-split`: the last commit that held the plugin, the Volumio 3 files and the shim together. Its README has the developer notes on the controller as it stood at 0.9.11: device ownership, queue mode, volume and the quality tier.

The release zips of 0.9.3 to 0.9.11 stay on the [releases of alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect/releases).

---

## Where the plugin is now

| You have | Where to go |
|---|---|
| A Volumio 4 player | The plugin store on the player. Source and support are Volumio's, in the `soloist_connect` folder of [volumio-plugins-sources-bookworm](https://github.com/volumio/volumio-plugins-sources-bookworm). |
| A Volumio 3 player | [Volumio 3](#volumio-3), below. |
| Another ALSA system, or a question about `libpulse.so.0` itself | [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect), the Pulse shim. It is the same library on every system. |

---

## Volumio 3

The plugin Volumio maintains is for Volumio 4. A Volumio 3 player runs Debian buster and needs a different install side. This repository holds the few files that differ and can assemble the plugin with them laid over it.

> **Best effort, and nothing more.** There is no schedule and no support, and nothing here promises that a Volumio 3 player keeps pace with the plugin on Volumio 4. The build is not in the plugin store and is not Volumio's; Volumio does not support it.

Where it stands:

- The build to install is `soloist_connect-0.9.11-buster.zip`, on the [v0.9.11 release of alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect/releases/tag/v0.9.11). It is the plugin as it stood before Volumio took over its maintenance, with Pulse shim 0.2.13.
- No build has been released from this repository.
- A later build may follow if there is a reason for one and the time to make it. None is planned.

To install it, copy the zip to `/home/volumio` on the player, then:

```
mkdir -p /home/volumio/soloist_connect
cd /home/volumio/soloist_connect
miniunzip /home/volumio/soloist_connect-0.9.11-buster.zip
volumio plugin install
```

The player installs the plugin's dependencies itself, as for any plugin folder. The zip carries its own README, with setup, settings and troubleshooting.

A problem with a Volumio 3 build goes to the [forum thread for the plugin](https://community.volumio.com/t/plugin-spotify-soloist-connect-for-volumio-incl-lossless/77256). Say that it is the Volumio 3 build, give the Volumio version and the board, and attach `journalctl -u soloist -u volumio --no-pager` with the API key redacted. Reports are read as time allows; an answer is not promised.

How a build is put together, for anyone who wants to make one, is in [`buster/README.md`](buster/README.md).

---

## Repository layout

| Path | What |
|---|---|
| `soloist_connect/` | The plugin, as Volumio's plugin sources hold it at the commit `UPSTREAM` names. Not edited here. |
| `UPSTREAM` | The repository, path and commit `soloist_connect/` is a copy of. |
| `buster/` | The Volumio 3 files and their guide, [`buster/README.md`](buster/README.md). |
| `scripts/`, `.github/workflows/` | The checks and the packaging of the Volumio 3 build. |
| `CHANGELOG.md` | The plugin's changelog up to 0.9.11, then the Volumio 3 builds made here. |
| `THIRD-PARTY-NOTICES.md` | Attribution for everything this project aggregates. |

The Soloist binary is never committed and never packaged.

---

## Where to report problems

| Symptom | Where it belongs |
|---|---|
| The plugin on Volumio 4 | Volumio, through the `soloist_connect` folder of [volumio-plugins-sources-bookworm](https://github.com/volumio/volumio-plugins-sources-bookworm). |
| A Volumio 3 build | The forum thread, as described under [Volumio 3](#volumio-3). |
| The Pulse shim (`libpulse.so.0`): playback, xruns, stop hangs, on any system | [alsa_soloist_connect](https://github.com/foonerd/alsa_soloist_connect/issues) |
| Soloist client bugs and crashes | [spotify/soloist issues](https://github.com/spotify/soloist/issues) (issue creation is currently restricted) |
| Soloist questions, support, feature requests | the [Spotify Developer Community](https://developer.spotify.com/community) thread linked from the Soloist docs |
| Spotify account, playback rights, Connect behaviour | Spotify support |
| Volumio core, the ALSA chain | Volumio's own trackers |

**Never post API keys, unredacted logs, crash reports or data directory contents in any public tracker.**
Spotify's documentation states this explicitly for Soloist, and it applies here too.

---

## Licence

MIT, Copyright (c) 2026 Just a nerd. See [LICENSE](LICENSE).

This repository aggregates third-party components and does not relicense, override or replace any of their terms.

| Component | Licence | Redistributed here |
|---|---|---|
| Spotify Soloist Connect, the Volumio plugin | MIT, see [`soloist_connect/LICENSE`](soloist_connect/LICENSE) | yes, `soloist_connect/` |
| The Volumio 3 files and the build scripts | MIT | yes |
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
- [nerd](https://github.com/foonerd/) took it over, carried it to the ALSA path and released every version up to 0.9.11.
- [chrisp429](https://github.com/chrisp429) made it run on Volumio 3 and tested it on a Raspberry Pi 3B+.
- Volumio maintains the plugin from 0.9.12 on.
