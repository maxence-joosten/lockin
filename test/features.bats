#!/usr/bin/env bats
# Profiles, tags, heatmap, doctor, version and the completion helper

load helpers

lists() { echo "$XDG_CONFIG_HOME/lockin/$1"; }
profile_dir() { echo "$XDG_CONFIG_HOME/lockin/profiles/$1"; }

# ── profiles ──────────────────────────────────────────────────────────────────

@test "profile new: copies the default lists" {
  "$LOCKIN" list >/dev/null
  run "$LOCKIN" profile new coding
  [ "$status" -eq 0 ]
  cmp "$(lists sites)" "$(profile_dir coding)/sites"
  cmp "$(lists apps)" "$(profile_dir coding)/apps"
}

@test "profile new --empty: no entries" {
  "$LOCKIN" profile new study --empty
  [ -z "$(grep -v '^#' "$(profile_dir study)/sites")" ]
  [ -z "$(grep -v '^#' "$(profile_dir study)/apps")" ]
}

@test "-p changes the profile's lists, not the default ones" {
  "$LOCKIN" profile new study --empty
  "$LOCKIN" add site youtube.com -p study
  "$LOCKIN" -p study add app discord
  grep -qx youtube.com "$(profile_dir study)/sites"
  grep -qx discord "$(profile_dir study)/apps"
  ! grep -qx discord "$(lists apps)"
}

@test "-p default is the normal lists" {
  "$LOCKIN" add site example.com -p default
  grep -qx example.com "$(lists sites)"
}

@test "a session uses the profile's sites" {
  "$LOCKIN" profile new study --empty
  "$LOCKIN" add site only-in-study.example -p study
  export FAKE_ARTTIME="cp \"$LOCKIN_HOSTS_FILE\" \"$BATS_TEST_TMPDIR/during\""
  run "$LOCKIN" 1 -w -p study
  [[ "$(strip_colors <<<"$output")" == *"profile: study"* ]]
  grep -q only-in-study.example "$BATS_TEST_TMPDIR/during"
  ! grep -q reddit.com "$BATS_TEST_TMPDIR/during"
}

@test "profile errors" {
  run "$LOCKIN" list -p nope
  [ "$status" -eq 1 ] && [[ "$output" == *"no profile 'nope'"* ]]
  "$LOCKIN" profile new coding
  run "$LOCKIN" profile new coding
  [ "$status" -eq 1 ] && [[ "$output" == *"already exists"* ]]
  run "$LOCKIN" profile new "a b"
  [ "$status" -eq 1 ] && [[ "$output" == *"letters, numbers"* ]]
  run "$LOCKIN" profile new ../escape
  [ "$status" -eq 1 ]
  run "$LOCKIN" list -p
  [ "$status" -eq 1 ] && [[ "$output" == *"needs a profile name"* ]]
}

@test "profile list and rm" {
  "$LOCKIN" profile new coding
  run "$LOCKIN" profile list
  [[ "$(strip_colors <<<"$output")" == *"coding"* ]]
  "$LOCKIN" profile rm coding
  [ ! -e "$(profile_dir coding)" ]
}

# ── tags ──────────────────────────────────────────────────────────────────────

@test "tag: shown at the start and written to the log" {
  run "$LOCKIN" 1 -t thesis
  [[ "$(strip_colors <<<"$output")" == *"tag: thesis"* ]]
  source "$LOCKIN"
  init_config
  START_TIME=$(date +%s) DURATION=25 TAG="exam prep"
  _log_session 25 1 0
  [ "$(tail -1 "$LOG_FILE" | cut -f7)" = "exam prep" ]
}

@test "tag: -t without a name is an error" {
  run "$LOCKIN" 25 -t
  [ "$status" -eq 1 ]
}

stats_fixture() {
  mkdir -p "$XDG_DATA_HOME/lockin"
  {
    printf '%s\t0\t25\t25\t1\t0\n' "$(date -d '-3 day' +%F)" # old row, no tag
    printf '%s\t0\t50\t50\t1\t0\tthesis\n' "$(date -d '-1 day' +%F)"
    printf '%s\t0\t50\t40\t0\t2\tthesis\n' "$(date +%F)"
    printf '%s\t0\t25\t25\t1\t0\tcoding\n' "$(date +%F)"
  } >"$XDG_DATA_HOME/lockin/sessions.tsv"
}

@test "stats: time per tag" {
  stats_fixture
  run "$LOCKIN" stats
  out=$(strip_colors <<<"$output")
  [[ "$out" == *"by tag"* ]]
  [[ "$out" =~ thesis\ +█+░*\ +1h\ 30m ]]
  [[ "$out" =~ \(no\ tag\)\ +█+░*\ +25m ]]
}

@test "stats -t: only that tag" {
  stats_fixture
  run "$LOCKIN" stats -t thesis
  out=$(strip_colors <<<"$output")
  [[ "$out" == *"stats · thesis"* ]]
  [[ "$out" == *"sessions       2 (1 completed, 50%)"* ]]
  [[ "$out" != *"by tag"* ]]
}

@test "stats -t: unknown tag" {
  stats_fixture
  run "$LOCKIN" stats -t nope
  [[ "$(strip_colors <<<"$output")" == *"no sessions with tag 'nope'"* ]]
}

# ── heatmap ───────────────────────────────────────────────────────────────────

@test "heatmap: 7 rows, 20 weeks, today's cell coloured" {
  mkdir -p "$XDG_DATA_HOME/lockin"
  printf '%s\t0\t150\t150\t1\t0\n' "$(date +%F)" >"$XDG_DATA_HOME/lockin/sessions.tsv"
  run "$LOCKIN" stats
  [[ "$output" == *"last 20 weeks"* ]]
  # monday row has 20 cells
  mon=$(grep -a 'mon ' <<<"$output" | tail -1)
  [ "$(grep -o '■' <<<"$mon" | wc -l)" -eq 20 ]
  # 2h+ gets the brightest green (colour 40); the legend has one too
  [ "$(grep -o '38;5;40m■' <<<"$output" | wc -l)" -eq 2 ]
}

# ── other commands ────────────────────────────────────────────────────────────

@test "--version" {
  run "$LOCKIN" --version
  [[ "$output" =~ ^lockin\ [0-9]+\.[0-9]+\.[0-9]+$ ]]
}

@test "doctor: reports a leftover block" {
  printf '# lockin-block\n# lockin-block end\n' >>"$LOCKIN_HOSTS_FILE"
  run "$LOCKIN" doctor
  [ "$status" -ne 0 ]
  [[ "$(strip_colors <<<"$output")" == *"sites are blocked"* ]]
}

@test "doctor: all good with a current install" {
  cp "$LOCKIN" "$FAKE_BIN/lockin"
  run env SHELL=/bin/sh "$LOCKIN" doctor
  [[ "$(strip_colors <<<"$output")" == *"all good"* ]]
}

@test "doctor: an old install that starts a session on any argument doesn't hang" {
  fake lockin 'read -r answer; echo "how many minutes?"'
  run timeout 10 "$LOCKIN" doctor
  [ "$status" -ne 124 ]
  [[ "$(strip_colors <<<"$output")" == *"older version"* ]]
}

@test "__complete: sites, apps, profiles, tags" {
  stats_fixture
  "$LOCKIN" profile new study --empty
  "$LOCKIN" add site youtube.com -p study
  [ "$("$LOCKIN" __complete apps)" = "$(printf 'vesktop\nsteam\nstremio')" ]
  [ "$("$LOCKIN" -p study __complete sites)" = youtube.com ]
  [ "$("$LOCKIN" __complete profiles)" = study ]
  [ "$("$LOCKIN" __complete tags)" = "$(printf 'coding\nthesis')" ]
}
