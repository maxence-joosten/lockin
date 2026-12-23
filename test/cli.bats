#!/usr/bin/env bats
# Commands, run the way a user runs them

load helpers

@test "first run creates the lists with defaults" {
  run "$LOCKIN" list
  [ "$status" -eq 0 ]
  grep -qx reddit.com "$XDG_CONFIG_HOME/lockin/sites"
  grep -qx vesktop "$XDG_CONFIG_HOME/lockin/apps"
}

@test "existing lists are never overwritten" {
  mkdir -p "$XDG_CONFIG_HOME/lockin"
  echo example.com >"$XDG_CONFIG_HOME/lockin/sites"
  "$LOCKIN" list
  [ "$(cat "$XDG_CONFIG_HOME/lockin/sites")" = example.com ]
}

@test "add site: normalizes the url" {
  run "$LOCKIN" add site https://www.News.ycombinator.com/item?id=1
  [ "$status" -eq 0 ]
  grep -qx news.ycombinator.com "$XDG_CONFIG_HOME/lockin/sites"
}

@test "add site: no duplicates" {
  "$LOCKIN" add site example.com
  run "$LOCKIN" add site www.example.com
  [[ "$output" == *"already on the list"* ]]
  [ "$(grep -cx example.com "$XDG_CONFIG_HOME/lockin/sites")" -eq 1 ]
}

@test "add several at once" {
  "$LOCKIN" add app foo bar
  grep -qx foo "$XDG_CONFIG_HOME/lockin/apps"
  grep -qx bar "$XDG_CONFIG_HOME/lockin/apps"
}

@test "rm: removes and keeps the comments" {
  "$LOCKIN" rm site reddit.com
  ! grep -qx reddit.com "$XDG_CONFIG_HOME/lockin/sites"
  grep -q '^#' "$XDG_CONFIG_HOME/lockin/sites"
}

@test "rm: something that isn't there" {
  run "$LOCKIN" rm app nothere
  [ "$status" -eq 0 ]
  [[ "$output" == *"isn't on the list"* ]]
}

@test "add: wrong kind is an error" {
  run "$LOCKIN" add thing foo
  [ "$status" -eq 1 ]
  [[ "$output" == *"expected 'site' or 'app'"* ]]
}

@test "add: missing name is an error" {
  run "$LOCKIN" add site
  [ "$status" -eq 1 ]
  [[ "$output" == *usage* ]]
}

@test "find: shows a running app under 'would be closed'" {
  new_app_name
  start_fake_app
  run "$LOCKIN" find "$APP"
  [[ "$(strip_colors <<<"$output")" == *"would be closed"* ]]
}

@test "find: nothing running" {
  run "$LOCKIN" find lockintestnothingrunning
  [[ "$output" == *"nothing running would be closed"* ]]
}

@test "session: invalid duration" {
  run "$LOCKIN" 0
  [ "$status" -eq 1 ]
  [[ "$output" == *"enter minutes"* ]]
}

@test "session: unknown option" {
  run "$LOCKIN" 25 -x
  [ "$status" -eq 1 ]
  [[ "$output" == *"unknown option '-x'"* ]]
}

@test "unblock: removes a leftover block" {
  printf '# lockin-block\n127.0.0.1  reddit.com\n# lockin-block end\n' >>"$LOCKIN_HOSTS_FILE"
  run "$LOCKIN" unblock
  [ "$status" -eq 0 ]
  [ "$(cat "$LOCKIN_HOSTS_FILE")" = "127.0.0.1  localhost" ]
}

@test "unblock: nothing to do" {
  run "$LOCKIN" unblock
  [[ "$output" == *"nothing blocked"* ]]
}

@test "help lists the commands" {
  run "$LOCKIN" help
  [ "$status" -eq 0 ]
  for cmd in list add rm find edit profile stats unblock doctor; do
    [[ "$output" == *"lockin $cmd"* ]] || {
      echo "missing: $cmd"
      return 1
    }
  done
}
