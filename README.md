# lockin

A terminal command that forces you into focus mode — blocks distracting websites, keeps distracting apps closed, runs a timed session with random ASCII art and tracks your focus stats.

![showcase](assets/showcase.gif)

## Features

- Blocks distracting sites system-wide via `/etc/hosts` — works in every browser, no extension needed
- Closes distracting apps, and **keeps them closed**: reopen one mid-session and lockin closes it again (with a desktop notification)
- Manage your block lists from the terminal: `lockin add site reddit.com`, `lockin add app discord`
- `lockin find <name>` shows exactly which running processes an app name catches
- Skip the questions with flags: `lockin 25 -A`
- Pomodoro mode: `lockin 25/5x4 -A` — sites and apps unlock during breaks and lock again after
- `lockin stats`: total focus time, streak, last 7 days chart, how often you got caught opening an app
- Shows a random quote at session start (sanitized to a single line to avoid UI breaks in `arttime`)
- Runs ASCII art countdown via [`arttime`](https://github.com/poetaman/arttime) (falls back to a built-in progress bar if arttime is not installed)
- Automatically unblocks sites after the session, even on ctrl+c or when the terminal is closed

## Usage

```
lockin                          start a session (asks everything)
lockin 25                       25 minutes, block nothing
lockin 25 -w | -a | -A          block sites | close apps | both
lockin 25/5x4 -A                pomodoro: 4 rounds of 25 min with 5 min breaks
lockin -P -A                    same, shortcut for 25/5x4

lockin list                     show blocked sites and apps
lockin add site <domain>...     e.g. lockin add site reddit.com
lockin add app <name>...        e.g. lockin add app discord
lockin rm site|app <name>...    remove from a list
lockin find <name>              show which running processes an app name catches
lockin edit [sites|apps]        open the lists in $EDITOR

lockin stats                    your focus stats
lockin unblock                  remove leftover blocks after a crash
lockin help                     show all commands
```

## Important Behavior

- `arttime` is interactive → you must exit it manually (this is intended). Time spent after the timer ends isn't counted in your stats.
- Apps stay blocked for the full duration of the session (checked every 5 seconds)
- Websites are unblocked only after `arttime` exits or the timer runs out
- Quotes are forcibly flattened into one line for compatibility
- arttime's own notifications are muted (its sound still plays); lockin sends its own when the timer ends, when a break starts or ends, and when it closes an app

## Requirements

- Linux (systemd-based distro recommended for DNS flushing)
- `bash`, `procps` (`pgrep`)
- `sudo` access (only for `/etc/hosts`)

### Optional but Recommended

- [`arttime`](https://github.com/poetaman/arttime) — ASCII countdown timer UI
- `fortune-mod` — random quotes (fallback included if not installed)
- `libnotify` (`notify-send`) — a notification when lockin closes an app mid-session

## Install

### 1. Install lockin

```bash
git clone https://github.com/maxence-joosten/lockin.git
cd lockin
mkdir -p ~/.local/bin
cp lockin ~/.local/bin/lockin
chmod +x ~/.local/bin/lockin
```

### 2. Ensure `~/.local/bin` is in PATH

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### 3. Run it

```bash
lockin
```

**Don't run it with `sudo`.** lockin asks for your password itself, only when it needs to edit `/etc/hosts`. Running the whole thing as root would put your lists and stats in root's home folder and break the notifications.

## Customization

The block lists are plain text files, one entry per line, created on first run:

- `~/.config/lockin/sites` — domains; `www.` is added automatically
- `~/.config/lockin/apps` — app names, matched case-insensitively

Use `lockin add` / `lockin rm`, or edit them directly with `lockin edit`.

### How app names are matched

An app name matches a process when it appears in the process name or in the program's path, so you don't need to know the exact name:

- `steam` catches `steam`, `steamwebhelper` and games started from `steamapps/`
- `vesktop` catches `/usr/lib/vesktop/vesktop` and Electron apps started as `electron .../vesktop/app.asar`

It does **not** match plain arguments, so `vim steam-notes.md` is left alone. Not sure? Open the app and run `lockin find <part of the name>`.

To see available `arttime` visuals:

```bash
ls /usr/share/arttime/textart/
```

## Pomodoro

Give the duration as `work/break` or `work/breakxrounds` (rounds default to 4):

```bash
lockin 25/5x4 -A     # 4 × 25 min, 5 min breaks
lockin 50/10x3 -w    # 3 × 50 min, 10 min breaks, only block sites
lockin -P -A         # shortcut for 25/5x4
```

arttime shows every round as a goal (`goal-1/7`, …). During breaks lockin unblocks your sites and lets you open apps again; when the break ends everything is blocked again. You get a notification at each switch. Only work time counts in your stats.

## Stats

Sessions are logged to `~/.local/share/lockin/sessions.tsv` (one line per session: date, start time, planned minutes, focused minutes, completed, apps caught). Sessions shorter than a minute aren't logged.

## If Something Goes Wrong

If lockin crashes mid-session and sites remain blocked:

```bash
lockin unblock
```

## License

MIT
