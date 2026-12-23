#!/usr/bin/env bats
# Full sessions with a fake arttime, a fake sudo and a temporary hosts file

load helpers

@test "sites are blocked during the session and unblocked after" {
  echo example.com >"$BATS_TEST_TMPDIR/sites"
  mkdir -p "$XDG_CONFIG_HOME/lockin" && mv "$BATS_TEST_TMPDIR/sites" "$XDG_CONFIG_HOME/lockin/sites"
  export FAKE_ARTTIME="cp \"$LOCKIN_HOSTS_FILE\" \"$BATS_TEST_TMPDIR/during\""

  run "$LOCKIN" 1 -w
  [ "$status" -eq 0 ]
  grep -q '127.0.0.1  example.com' "$BATS_TEST_TMPDIR/during"
  grep -q '::1        www.example.com' "$BATS_TEST_TMPDIR/during"
  [ "$(cat "$LOCKIN_HOSTS_FILE")" = "127.0.0.1  localhost" ]
}

@test "a leftover block from a crash is replaced by the current list" {
  mkdir -p "$XDG_CONFIG_HOME/lockin" && echo new.example >"$XDG_CONFIG_HOME/lockin/sites"
  printf '# lockin-block\n127.0.0.1  old.example\n# lockin-block end\n' >>"$LOCKIN_HOSTS_FILE"
  export FAKE_ARTTIME="cp \"$LOCKIN_HOSTS_FILE\" \"$BATS_TEST_TMPDIR/during\""

  "$LOCKIN" 1 -w
  ! grep -q old.example "$BATS_TEST_TMPDIR/during"
  grep -q new.example "$BATS_TEST_TMPDIR/during"
  [ "$(grep -c 'lockin-block end' "$BATS_TEST_TMPDIR/during")" -eq 1 ]
}

@test "running apps are closed when the session starts" {
  new_app_name
  mkdir -p "$XDG_CONFIG_HOME/lockin" && echo "$APP" >"$XDG_CONFIG_HOME/lockin/apps"
  start_fake_app

  run "$LOCKIN" 1 -a
  [[ "$(strip_colors <<<"$output")" == *"closed $APP"* ]]
  ! app_running
}

@test "the watchdog closes an app opened mid-session and it shows in the summary" {
  new_app_name
  mkdir -p "$XDG_CONFIG_HOME/lockin" && echo "$APP" >"$XDG_CONFIG_HOME/lockin/apps"
  # open the app while "arttime" runs, then wait for the watchdog
  export FAKE_ARTTIME="(exec -a $APP sleep 9999) & sleep 4"

  run "$LOCKIN" 1 -a
  ! app_running
  [[ "$(strip_colors <<<"$output")" == *"caught you opening $APP 1×"* ]]
  grep -q "closed $APP" "$BATS_TEST_TMPDIR/notifications"
}

@test "nothing is left behind after a session" {
  export TMPDIR="$BATS_TEST_TMPDIR/tmp" && mkdir -p "$TMPDIR"
  "$LOCKIN" 1 -A
  [ -z "$(ls -A "$TMPDIR")" ]
}

@test "arttime gets every goal and its own notifications are muted" {
  export FAKE_ARTTIME='echo "$*" >"'"$BATS_TEST_TMPDIR"'/args"; notify-send ARTTIME'
  "$LOCKIN" 25/5x2
  grep -q -- '-g 25m;30m;55m' "$BATS_TEST_TMPDIR/args"
  ! grep -q ARTTIME "$BATS_TEST_TMPDIR/notifications" 2>/dev/null
}

@test "short sessions are not logged" {
  "$LOCKIN" 1
  [ ! -s "$XDG_DATA_HOME/lockin/sessions.tsv" ]
}

@test "log: a finished session is written as one row" {
  source "$LOCKIN"
  init_config
  START_TIME=$(date -d '2026-12-01 10:00' +%s) DURATION=25
  _log_session 25 1 2
  # date, start, planned, focused, completed, caught, tag (empty)
  [ "$(cat "$LOG_FILE")" = "$(printf '2026-12-01\t%s\t25\t25\t1\t2\t' "$START_TIME")" ]
}

@test "stats: totals, completion and streak" {
  mkdir -p "$XDG_DATA_HOME/lockin"
  for i in 0 1 2 5; do
    printf '%s\t0\t25\t25\t1\t1\n' "$(date -d "-$i day" +%F)"
  done >"$XDG_DATA_HOME/lockin/sessions.tsv"
  printf '%s\t0\t50\t10\t0\t0\n' "$(date +%F)" >>"$XDG_DATA_HOME/lockin/sessions.tsv"

  run "$LOCKIN" stats
  out=$(strip_colors <<<"$output")
  [[ "$out" == *"sessions       5 (4 completed, 80%)"* ]]
  [[ "$out" == *"total focus    1h 50m"* ]]
  [[ "$out" == *"today          35m"* ]]
  [[ "$out" == *"streak         3 day(s) 🔥"* ]]
  [[ "$out" == *"apps caught    4"* ]]
}

@test "stats: no sessions yet" {
  run "$LOCKIN" stats
  [[ "$(strip_colors <<<"$output")" == *"no sessions yet"* ]]
}
