#!/usr/bin/env bats
# Single functions, loaded by sourcing the script

load helpers

setup_file() {
  export LOCKIN="$BATS_TEST_DIRNAME/../lockin"
}

src() {
  # shellcheck source=../lockin
  source "$LOCKIN"
}

@test "duration: plain minutes is one round" {
  src
  _parse_duration 25
  [ "$WORK" -eq 25 ] && [ "$BREAK" -eq 0 ] && [ "$ROUNDS" -eq 1 ] && [ "$DURATION" -eq 25 ]
}

@test "duration: work/break defaults to 4 rounds" {
  src
  _parse_duration 25/5
  [ "$WORK" -eq 25 ] && [ "$BREAK" -eq 5 ] && [ "$ROUNDS" -eq 4 ] && [ "$DURATION" -eq 100 ]
}

@test "duration: work/breakxrounds" {
  src
  _parse_duration 50/10x3
  [ "$WORK" -eq 50 ] && [ "$BREAK" -eq 10 ] && [ "$ROUNDS" -eq 3 ] && [ "$DURATION" -eq 150 ]
}

@test "duration: leading zeros are not octal" {
  src
  _parse_duration 08
  [ "$WORK" -eq 8 ]
}

@test "duration: invalid input is rejected" {
  src
  for bad in 0 abc 25/ /5 25/5x0 25x4 -5 "" "25 5"; do
    run _parse_duration "$bad"
    [ "$status" -ne 0 ] || {
      echo "accepted: '$bad'"
      return 1
    }
  done
}

@test "goal time: arttime format" {
  src
  [ "$(_goal_time 25)" = 25m ]
  [ "$(_goal_time 60)" = 1h ]
  [ "$(_goal_time 85)" = 1h25m ]
  [ "$(_goal_time 120)" = 2h ]
}

@test "arttime goals: one goal per phase end" {
  src
  _parse_duration 25/5x4
  [ "$(_arttime_goals)" = "25m;30m;55m;1h;1h25m;1h30m;1h55m" ]
  _parse_duration 90
  [ "$(_arttime_goals)" = "1h30m" ]
}

@test "normalize site: strips scheme, www, path, port and case" {
  src
  [ "$(_normalize_site https://www.Reddit.com/r/linux)" = reddit.com ]
  [ "$(_normalize_site http://old.reddit.com:443/)" = old.reddit.com ]
  [ "$(_normalize_site YouTube.com)" = youtube.com ]
}

@test "blocked hosts: www. is added once" {
  src
  BLOCKED_SITES=(reddit.com www.example.com old.reddit.com)
  run _blocked_hosts
  [ "$output" = "$(printf '%s\n' old.reddit.com reddit.com www.example.com www.old.reddit.com www.reddit.com)" ]
}

@test "read list: comments, whitespace and empty lines are ignored" {
  src
  printf '# comment\n  reddit.com  \n\nyoutube.com # inline\n' >"$BATS_TEST_TMPDIR/list"
  run _read_list "$BATS_TEST_TMPDIR/list"
  [ "$output" = "$(printf 'reddit.com\nyoutube.com')" ]
}

@test "format minutes" {
  src
  [ "$(_fmt_minutes 0)" = 0m ]
  [ "$(_fmt_minutes 59)" = 59m ]
  [ "$(_fmt_minutes 60)" = "1h 00m" ]
  [ "$(_fmt_minutes 135)" = "2h 15m" ]
}

@test "app matching: process name, case-insensitive" {
  src
  new_app_name
  start_fake_app
  run _find_pids "${APP^^}"
  [ -n "$output" ]
}

@test "app matching: a word that is only an argument is left alone" {
  src
  new_app_name
  # like `vim notes.md`: the word is only an argument of another program
  tail -f /dev/null "$APP-notes.md" >/dev/null 2>&1 &
  local pid=$!
  sleep 0.3
  ps -o args= -p "$pid" | grep -q -- "$APP-notes.md" # the process really runs
  run _find_pids "$APP"
  kill "$pid" 2>/dev/null || true
  [ -z "$output" ]
}

@test "app matching: regex characters in a name are literal" {
  src
  run _find_pids "s.eep"
  [ -z "$output" ]
}

@test "browser connections: only the browser's web connections are reset" {
  src
  export FAKE_SS_OUTPUT='tcp 0 0 192.168.1.46:56416 34.107.243.93:443 users:(("zen-bin",pid=5333,fd=106))
tcp 0 0 [2a02:a03f::c7b9]:32958 [2a12:f680:86:0:face:b00c:3333:a3f]:443 users:(("zen-bin",pid=5333,fd=177))
tcp 0 0 192.168.1.46:40000 1.2.3.4:443 users:(("steam",pid=42,fd=7))
tcp 0 0 192.168.1.46:41000 5.6.7.8:443 users:(("chromium",pid=77,fd=9))'
  _drop_browser_connections
  run cat "$BATS_TEST_TMPDIR/ss-kills"
  [[ "$output" == *"sport = :32958 or sport = :41000 or sport = :56416"* ]]
  [[ "$output" != *40000* ]] # steam is left alone
}

@test "browser connections: nothing to reset, no kill call" {
  src
  _drop_browser_connections
  [ ! -e "$BATS_TEST_TMPDIR/ss-kills" ]
}
