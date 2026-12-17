# Fish completions for the isleap CLI (scripts/isleap).
# Linked into ~/.config/fish/completions/isleap.fish by install.sh.

set -l __isleap_drawers launcher dashboard controlcenter power audio network bluetooth battery
set -l __isleap_tabs dashboard media performance weather
set -l __isleap_pages appearance bar monitors drawers dashboard launcher files notifications wallpaper animations keybinds services about
set -l __isleap_schemes scheme-tonal-spot scheme-vibrant scheme-expressive scheme-fidelity scheme-content scheme-neutral scheme-monochrome scheme-rainbow scheme-fruit-salad scheme-smart

complete -c isleap -f

# Top-level commands
complete -c isleap -n __fish_use_subcommand -s h -l help -d "Show help"
complete -c isleap -n __fish_use_subcommand -l version -d "Print the isleap CLI version"
complete -c isleap -n __fish_use_subcommand -a toggle -d "Toggle a drawer"
complete -c isleap -n __fish_use_subcommand -a open -d "Open a drawer"
complete -c isleap -n __fish_use_subcommand -a close -d "Close any open drawer"
complete -c isleap -n __fish_use_subcommand -a drawers -d "List drawer names"
complete -c isleap -n __fish_use_subcommand -a dashboard -d "Show or switch the dashboard tab"
complete -c isleap -n __fish_use_subcommand -a settings -d "Control the settings window"
complete -c isleap -n __fish_use_subcommand -a files -d "Control the file manager"
complete -c isleap -n __fish_use_subcommand -a notifs -d "Notifications and do-not-disturb"
complete -c isleap -n __fish_use_subcommand -a wallpaper -d "Get, set or randomize the wallpaper"
complete -c isleap -n __fish_use_subcommand -a theme -d "Mode, scheme and contrast"
complete -c isleap -n __fish_use_subcommand -a lock -d "Lock the session"
complete -c isleap -n __fish_use_subcommand -a brightness -d "Change screen brightness"
complete -c isleap -n __fish_use_subcommand -a media -d "Control media playback"
complete -c isleap -n __fish_use_subcommand -a status -d "Show shell and appearance state"
complete -c isleap -n __fish_use_subcommand -a version -d "Print the isleap CLI version"
complete -c isleap -n __fish_use_subcommand -a help -d "Show help"

# toggle / open <drawer>
complete -c isleap -n "__fish_seen_subcommand_from toggle open; and test (count (commandline -opc)) -eq 2" -a "$__isleap_drawers" -d "Drawer"

# dashboard [tab [id]]
complete -c isleap -n "__fish_seen_subcommand_from dashboard; and test (count (commandline -opc)) -eq 2" -a tab -d "Dashboard tab"
complete -c isleap -n "__fish_seen_subcommand_from dashboard; and contains -- tab (commandline -opc); and test (count (commandline -opc)) -eq 3" -a "$__isleap_tabs" -d "Tab"

# settings [toggle|open|close|page <id>]
complete -c isleap -n "__fish_seen_subcommand_from settings; and test (count (commandline -opc)) -eq 2" -a "toggle open close page" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from settings; and test (commandline -opc)[-1] = page" -a "$__isleap_pages" -d "Settings page"

# files [launch|open <path>|toggle|close|count]
complete -c isleap -n "__fish_seen_subcommand_from files; and test (count (commandline -opc)) -eq 2" -a "launch open toggle close count" -d "Action"
complete -c isleap -n "test (commandline -opc)[-1] = open; and contains -- files (commandline -opc)" -F

# notifs [count|list|clear|dnd [on|off|toggle]]
complete -c isleap -n "__fish_seen_subcommand_from notifs; and test (count (commandline -opc)) -eq 2" -a "count list clear dnd" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from notifs; and test (commandline -opc)[-1] = dnd" -a "on off toggle status" -d "Do not disturb"

# wallpaper [get|set <path>|random]
complete -c isleap -n "__fish_seen_subcommand_from wallpaper; and test (count (commandline -opc)) -eq 2" -a "get set random" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from wallpaper; and test (commandline -opc)[-1] = set" -F

# theme [get|dark|light|scheme <name>|contrast <n>]
complete -c isleap -n "__fish_seen_subcommand_from theme; and test (count (commandline -opc)) -eq 2" -a "get show dark light scheme contrast" -d "Theme option"
complete -c isleap -n "__fish_seen_subcommand_from theme; and test (commandline -opc)[-1] = scheme" -a "$__isleap_schemes" -d "Scheme type"

# brightness up|down [pct]
complete -c isleap -n "__fish_seen_subcommand_from brightness; and test (count (commandline -opc)) -eq 2" -a "up down" -d "Direction"

# media play-pause|next|prev|stop
complete -c isleap -n "__fish_seen_subcommand_from media; and test (count (commandline -opc)) -eq 2" -a "play-pause next prev stop" -d "Media action"
