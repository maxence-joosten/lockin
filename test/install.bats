#!/usr/bin/env bats
# install.sh, into temporary folders

load helpers

INSTALL="$BATS_TEST_DIRNAME/../install.sh"

install_env() {
  export LOCKIN_BIN_DIR="$BATS_TEST_TMPDIR/bin-installed"
  export SHELL=/bin/bash
}

@test "install: script and completions" {
  install_env
  run "$INSTALL"
  [ "$status" -eq 0 ]
  [ -x "$LOCKIN_BIN_DIR/lockin" ]
  cmp "$LOCKIN_BIN_DIR/lockin" "$LOCKIN"
  [ -f "$XDG_DATA_HOME/bash-completion/completions/lockin" ]
  if command -v fish >/dev/null; then [ -f "$XDG_CONFIG_HOME/fish/completions/lockin.fish" ]; fi
  if command -v zsh >/dev/null; then [ -f "$XDG_DATA_HOME/zsh/site-functions/_lockin" ]; fi
}

@test "install: says how to add the folder to PATH" {
  install_env
  run "$INSTALL"
  [[ "$(strip_colors <<<"$output")" == *"is not in your PATH yet"* ]]
  PATH="$LOCKIN_BIN_DIR:$PATH" run "$INSTALL"
  [[ "$(strip_colors <<<"$output")" != *"is not in your PATH yet"* ]]
}

@test "uninstall: removes everything it installed, keeps lists and stats" {
  install_env
  "$INSTALL"
  "$LOCKIN" list >/dev/null # creates the lists
  run "$INSTALL" --uninstall
  [ "$status" -eq 0 ]
  [ ! -e "$LOCKIN_BIN_DIR/lockin" ]
  [ ! -e "$XDG_DATA_HOME/bash-completion/completions/lockin" ]
  [ ! -e "$XDG_CONFIG_HOME/fish/completions/lockin.fish" ]
  [ -f "$XDG_CONFIG_HOME/lockin/sites" ]
}

@test "install: unknown option" {
  run "$INSTALL" --nope
  [ "$status" -eq 1 ]
}
