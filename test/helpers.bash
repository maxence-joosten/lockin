# shellcheck shell=bash disable=SC2034,SC2016
# (LOCKIN is used by the .bats files; the fake tools are meant to expand later, not now)
# Shared setup: every test gets its own config, data, hosts file and fake
# system tools, so nothing on the real machine is touched.

LOCKIN="$BATS_TEST_DIRNAME/../lockin"

setup() {
  export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/config"
  export XDG_DATA_HOME="$BATS_TEST_TMPDIR/data"
  export LOCKIN_HOSTS_FILE="$BATS_TEST_TMPDIR/hosts"
  export LOCKIN_WATCH_INTERVAL=1
  export TERM=dumb
  printf '127.0.0.1  localhost\n' >"$LOCKIN_HOSTS_FILE"

  # fake tools that would otherwise need root or touch the desktop
  FAKE_BIN="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$FAKE_BIN"
  fake sudo '
    while [[ "$1" == -* ]]; do shift; done   # drop -v, -n
    [[ $# -eq 0 ]] && exit 0
    exec "$@"'
  fake resolvectl 'exit 0'
  fake systemd-resolve 'exit 0'
  # fake ss: lists $FAKE_SS_OUTPUT (if set), logs kill (-K) calls instead of doing them
  fake ss '
    if [[ " $* " == *" -K "* ]]; then echo "$*" >>"'"$BATS_TEST_TMPDIR"'/ss-kills"
    else [[ -n "$FAKE_SS_OUTPUT" ]] && printf "%s\n" "$FAKE_SS_OUTPUT"; fi
    exit 0'
  export LOCKIN_RESWEEP_DELAY=1
  fake notify-send 'echo "$*" >>"'"$BATS_TEST_TMPDIR"'/notifications"'
  fake clear 'exit 0'
  # the fake arttime runs $FAKE_ARTTIME (if set) instead of showing a timer
  fake arttime '[[ -n "$FAKE_ARTTIME" ]] && eval "$FAKE_ARTTIME"; exit 0'
  export PATH="$FAKE_BIN:$PATH"
}

teardown() {
  # stop anything a test started under a fake app name
  [[ -n "${APP:-}" ]] && pkill -x -f "$APP 9999" 2>/dev/null
  return 0
}

fake() { # $1 = command name, $2 = script body
  printf '#!/usr/bin/env bash\n%s\n' "$2" >"$FAKE_BIN/$1"
  chmod +x "$FAKE_BIN/$1"
}

# unique name, so a test can never match a real app on the machine
new_app_name() {
  APP="lockintest$RANDOM$RANDOM"
}

start_fake_app() { # starts a process called $APP
  (exec -a "$APP" sleep 9999) &
  disown
  sleep 0.3
}

app_running() {
  pgrep -x -f "$APP 9999" >/dev/null
}

strip_colors() {
  sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g'
}
