# fish completions for lockin

set -l commands add rm remove list ls edit find profile profiles stats unblock doctor help version

# "-p <name>" from the command line, so lists come from that profile
function __lockin_profile_args
    set -l tokens (commandline -opc)
    for i in (seq (count $tokens))
        if contains -- $tokens[$i] -p --profile
            set -l next (math $i + 1)
            test $next -le (count $tokens); and printf '%s\n' -p $tokens[$next]
        end
    end
end

function __lockin_values
    lockin (__lockin_profile_args) __complete $argv 2>/dev/null
end

complete -c lockin -f

# commands
set -l first "not __fish_seen_subcommand_from $commands"
complete -c lockin -n $first -a add -d 'add a site or app to a list'
complete -c lockin -n $first -a rm -d 'remove a site or app from a list'
complete -c lockin -n $first -a list -d 'show the block lists'
complete -c lockin -n $first -a edit -d 'open the lists in $EDITOR'
complete -c lockin -n $first -a find -d 'show which processes an app name catches'
complete -c lockin -n $first -a profile -d 'manage profiles'
complete -c lockin -n $first -a stats -d 'show your focus stats'
complete -c lockin -n $first -a unblock -d 'remove leftover blocks after a crash'
complete -c lockin -n $first -a doctor -d 'check that everything is set up right'
complete -c lockin -n $first -a help -d 'show all commands'
complete -c lockin -n $first -a '25 50 90' -d minutes
complete -c lockin -n $first -a '25/5x4 50/10x3' -d pomodoro

# session options
complete -c lockin -n $first -s w -l web -d 'block sites'
complete -c lockin -n $first -s a -l apps -d 'close apps'
complete -c lockin -n $first -s A -l all -d 'block sites and close apps'
complete -c lockin -n $first -s P -l pomodoro -d 'pomodoro: 25/5x4'
complete -c lockin -n $first -l version -d 'show the version'
complete -c lockin -n "$first; or __fish_seen_subcommand_from stats" -s t -l tag -x -a '(__lockin_values tags)' -d 'tag'
complete -c lockin -s p -l profile -x -a '(__lockin_values profiles) default' -d 'use a profile'

# add / rm
complete -c lockin -n "__fish_seen_subcommand_from add rm remove; and not __fish_seen_subcommand_from site app profile profiles" -a 'site app'
complete -c lockin -n "__fish_seen_subcommand_from rm remove; and __fish_seen_subcommand_from site; and not __fish_seen_subcommand_from profile profiles" -a '(__lockin_values sites)'
complete -c lockin -n "__fish_seen_subcommand_from rm remove; and __fish_seen_subcommand_from app; and not __fish_seen_subcommand_from profile profiles" -a '(__lockin_values apps)'

# edit
complete -c lockin -n "__fish_seen_subcommand_from edit" -a 'sites apps'

# profile
complete -c lockin -n "__fish_seen_subcommand_from profile profiles; and not __fish_seen_subcommand_from list new rm" -a list -d 'show your profiles'
complete -c lockin -n "__fish_seen_subcommand_from profile profiles; and not __fish_seen_subcommand_from list new rm" -a new -d 'create a profile'
complete -c lockin -n "__fish_seen_subcommand_from profile profiles; and not __fish_seen_subcommand_from list new rm" -a rm -d 'delete a profile'
complete -c lockin -n "__fish_seen_subcommand_from profile profiles; and __fish_seen_subcommand_from rm" -a '(__lockin_values profiles)'
complete -c lockin -n "__fish_seen_subcommand_from profile profiles; and __fish_seen_subcommand_from new" -l empty -d 'start with empty lists'
