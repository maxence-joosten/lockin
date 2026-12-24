# Changelog

All notable changes to lockin. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and lockin uses [semantic versioning](https://semver.org/).

## [Unreleased]

### Fixed

- Blocked sites kept loading after a pomodoro break, because the browser reused the connections it opened during the break; lockin now resets the browser's open connections when it blocks sites, and once more ~2 minutes later for pages that still had the address cached

## [2.0.0] - 2026-12-23

### Added

- **App watchdog**: blocked apps stay closed for the whole session; reopen one and lockin closes it again, with a desktop notification and a "caught you opening …" summary at the end
- **Block lists in `~/.config/lockin`**, managed with `lockin add`, `rm`, `list` and `edit`
- `lockin find <name>` shows which running processes an app name catches
- **Flags** to skip the questions: `lockin 25 -w`, `-a`, `-A`
- **Pomodoro mode**: `lockin 25/5x4`, or `-P`; sites and apps unlock during breaks and lock again after
- **Profiles** with their own lists: `lockin profile new|rm|list`, and `-p <name>` on any command
- **Tags**: `lockin 50 -t thesis`; stats show the time per tag, and `lockin stats -t thesis` filters on one
- **Stats**: `lockin stats` with totals, streak, longest session, apps caught, a last-7-days chart and a contributions-style heatmap of the last 20 weeks
- `lockin unblock` to remove leftover blocks after a crash
- `lockin doctor` checks the tools, the install, completions and leftover blocks
- `lockin --version`
- **Shell completions** for bash, fish and zsh, including your own sites, apps, profiles and tags
- **`install.sh`**: installs lockin and the completions without sudo, from a clone or with `curl | bash`, and `--uninstall`

### Changed

- Apps are matched by process name and program path instead of the full command line, so `vim steam-notes.md` is no longer killed
- sudo is asked once per session and kept alive, so the unblock at the end of a long session doesn't ask again
- Running lockin with sudo is refused; it asks for sudo itself when it needs it
- arttime's own notifications are muted; lockin sends its own, with lockin as the sender
- Sites are blocked for IPv6 too, and `www.` is added automatically

### Fixed

- ctrl+c while apps were being closed left the sites blocked
- A leftover block from a crashed session stopped a new session from applying the current list
- Closing the terminal mid-session now unblocks the sites

## [1.0.0] - 2026-04-30

### Added

- First version: blocks sites via `/etc/hosts`, closes apps, random quote and an arttime countdown with a fallback progress bar

[2.0.0]: https://github.com/maxence-joosten/lockin/compare/363c54d...v2.0.0
[1.0.0]: https://github.com/maxence-joosten/lockin/tree/363c54d
