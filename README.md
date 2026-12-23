# lockin

[![ci](https://github.com/maxence-joosten/lockin/actions/workflows/ci.yml/badge.svg)](https://github.com/maxence-joosten/lockin/actions/workflows/ci.yml)

A terminal command that forces you into focus mode: it blocks distracting websites, keeps distracting apps closed, runs a timed session with random ASCII art and tracks your focus stats.

![a lockin session: an app gets closed, arttime runs, and reopening the app gets caught](assets/showcase.gif)

## Features

- **Blocks sites** system-wide via `/etc/hosts`, so it works in every browser without an extension
- **Closes apps and keeps them closed**: reopen one mid-session and lockin closes it again, with a desktop notification
- **Pomodoro mode**: `lockin 25/5x4`. Sites and apps unlock during breaks and lock again after
- **Profiles**: different lists for different work, like `-p study` or `-p coding`
- **Tags and stats**: tag sessions with `-t thesis`, and see your time per tag, streak and a contributions-style heatmap
- **Terminal-first**: manage everything with `lockin add`, `rm`, `list`, `find`, with tab completion for bash, fish and zsh
- Random quote at the start and an ASCII art countdown via [arttime](https://github.com/poetaman/arttime), or a built-in progress bar without it
- Cleans up after itself: sites are unblocked after the session, also on ctrl+c or when the terminal is closed

## Install

```bash
git clone https://github.com/maxence-joosten/lockin.git
cd lockin
./install.sh
```

Or without cloning:

```bash
curl -fsSL https://raw.githubusercontent.com/maxence-joosten/lockin/main/install.sh | bash
```

The installer:

- puts `lockin` in `~/.local/bin` and installs the shell completions
- checks the dependencies and tells you what's missing for your distro
- tells you how to add `~/.local/bin` to your `PATH` if it isn't there yet

No sudo needed. To remove it again: `./install.sh --uninstall`. Your lists and stats are kept.

**Don't run lockin with `sudo`.** It asks for your password itself, only when it needs to edit `/etc/hosts`.

Run `lockin doctor` to check that everything is set up right.

### Requirements

- Linux with `bash` 4+, `procps` (`pgrep`), GNU coreutils and `sudo`
- systemd-resolved recommended, so the DNS cache gets flushed

Optional:

- [arttime](https://github.com/poetaman/arttime): the ASCII art timer
- `fortune-mod`: random quotes (built-in quotes otherwise)
- `libnotify` (`notify-send`): desktop notifications

## Usage

```
lockin                          start a session (asks everything)
lockin 25                       25 minutes, block nothing
lockin 25 -w | -a | -A          block sites | close apps | both
lockin 25/5x4 -A                pomodoro: 4 rounds of 25 min with 5 min breaks
lockin -P -A                    same, shortcut for 25/5x4
lockin 25 -A -p coding          use the lists of a profile
lockin 50 -A -t thesis          tag the session, see the time per tag in stats

lockin list                     show blocked sites and apps
lockin add site <domain>...     e.g. lockin add site reddit.com
lockin add app <name>...        e.g. lockin add app discord
lockin rm site|app <name>...    remove from a list
lockin find <name>              show which running processes an app name catches
lockin edit [sites|apps]        open the lists in $EDITOR

lockin profile list             show your profiles
lockin profile new <name>       new profile, copied from your lists (--empty for none)
lockin profile rm <name>        delete a profile

lockin stats [-t <tag>]         your focus stats, optionally for one tag
lockin unblock                  remove leftover blocks after a crash
lockin doctor                   check that everything is set up right
lockin --version                show the version
```

`-p <name>` works with `list`, `add`, `rm`, `edit` and sessions.

## Block lists

![adding a site and an app, and checking which processes an app name catches](assets/lists.gif)

The lists are plain text files, one entry per line, created on first run:

- `~/.config/lockin/sites`: domains; `www.` is added automatically
- `~/.config/lockin/apps`: app names, matched case-insensitively

Use `lockin add` and `lockin rm`, or edit the files with `lockin edit`. URLs are cleaned up, so `lockin add site https://www.youtube.com/watch?v=…` adds `youtube.com`.

### How app names are matched

You don't need to know the exact process name. An app matches when its name appears in the process name or in the program's path:

- `steam` catches `steam`, `steamwebhelper` and games started from `steamapps/`
- `vesktop` catches `/usr/lib/vesktop/vesktop`, and Electron apps started as `electron …/vesktop/app.asar`

It does **not** match plain arguments, so `vim steam-notes.md` is left alone. Not sure? Open the app and run `lockin find <part of the name>`.

### Profiles

A profile has its own sites and apps, for when different work needs different blocks: YouTube for coding tutorials, but not while studying.

```bash
lockin profile new study            # copy of your normal lists
lockin profile new coding --empty   # start empty
lockin add site youtube.com -p study
lockin 50 -A -p study
```

Profiles live in `~/.config/lockin/profiles/<name>/`. Your normal lists are the `default` profile.

## Pomodoro

![a pomodoro session with a profile](assets/pomodoro.gif)

Give the duration as `work/break` or `work/breakxrounds`. Rounds default to 4.

```bash
lockin 25/5x4 -A     # 4 × 25 min, 5 min breaks
lockin 50/10x3 -w    # 3 × 50 min, 10 min breaks, only block sites
lockin -P -A         # shortcut for 25/5x4
```

arttime shows every round as a goal (`goal-1/7`, …). During breaks, lockin unblocks your sites and lets you open apps again. When the break ends, everything is blocked again. You get a notification at each switch, and only work time counts in your stats.

## Stats

![lockin stats with time per tag and a heatmap](assets/stats.gif)

`lockin stats` shows:

- your sessions and how many you finished
- your total focus time, today and the last 7 days
- your streak (days in a row with a finished session)
- your longest session, and how often you got caught opening a blocked app
- time per tag, a chart of the last 7 days and a heatmap of the last 20 weeks

`lockin stats -t thesis` shows the same for one tag.

Sessions are logged to `~/.local/share/lockin/sessions.tsv`, one line per session: date, start time, planned minutes, focused minutes, completed, apps caught, tag. Sessions shorter than a minute aren't logged, and time arttime stays open after the timer ends isn't counted.

## Good to know

- `arttime` is interactive: press `q` to end the session (this is intended). Sites are unblocked once it exits.
- Apps are checked every 5 seconds during a session.
- arttime's own notifications are muted (its sound still plays). lockin sends its own when the timer ends, when a break starts or ends, and when it closes an app.
- Browsers with DNS-over-HTTPS, or a tab that was already open, can sometimes still reach a blocked site. Test it once with `lockin 1 -w`.

## If something goes wrong

Sites still blocked after a crash:

```bash
lockin unblock
```

Not sure what's wrong? `lockin doctor` checks the tools, your install, the completions and leftover blocks.

## Development

```bash
bats test                                  # tests (bats-core)
shellcheck lockin install.sh               # lint
```

The tests use temporary folders, a fake `sudo` and a temporary hosts file, so they never touch your real `/etc/hosts`, lists or apps. Commits follow [Conventional Commits](https://www.conventionalcommits.org/). See the [changelog](CHANGELOG.md) for what changed.

## License

MIT
