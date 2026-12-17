# Fish completions for the isleap CLI (scripts/isleap).
# Linked into ~/.config/fish/completions/isleap.fish by install.sh.

set -l __isleap_drawers launcher dashboard controlcenter power audio network bluetooth battery
set -l __isleap_tabs dashboard media performance weather
set -l __isleap_pages appearance bar monitors drawers dashboard launcher files notifications wallpaper animations keybinds cli services about
set -l __isleap_variants tonalspot vibrant expressive fidelity fruitsalad monochrome neutral rainbow content
set -l __isleap_shell_ext drawers mpris wallpaper notifs settings dashboard files status

complete -c isleap -f

# Top-level commands
complete -c isleap -n __fish_use_subcommand -s v -l version -d "Print the isleap CLI version"
complete -c isleap -n __fish_use_subcommand -a shell -d "Start the shell or message it"
complete -c isleap -n __fish_use_subcommand -a toggle -d "Toggle a special workspace"
complete -c isleap -n __fish_use_subcommand -a scheme -d "Manage the colour scheme"
complete -c isleap -n __fish_use_subcommand -a wallpaper -d "Manage the wallpaper"
complete -c isleap -n __fish_use_subcommand -a screenshot -d "Take a screenshot"
complete -c isleap -n __fish_use_subcommand -a record -d "Start a screen recording"
complete -c isleap -n __fish_use_subcommand -a clipboard -d "Open clipboard history"
complete -c isleap -n __fish_use_subcommand -a emoji -d "Emoji/glyph utilities"
complete -c isleap -n __fish_use_subcommand -a resizer -d "Window resizer"
complete -c isleap -n __fish_use_subcommand -a install -d "Install/link isleap-shell"
complete -c isleap -n __fish_use_subcommand -a update -d "Update the isleap-shell checkout"
complete -c isleap -n __fish_use_subcommand -a brightness -d "Change screen brightness"
complete -c isleap -n __fish_use_subcommand -a lock -d "Lock the session"

# shell options and extensions
complete -c isleap -n "__fish_seen_subcommand_from shell" -s d -l daemon -d "Start the shell detached"
complete -c isleap -n "__fish_seen_subcommand_from shell" -s r -l restart -d "Kill and restart the shell"
complete -c isleap -n "__fish_seen_subcommand_from shell" -s k -l kill -d "Kill the shell"
complete -c isleap -n "__fish_seen_subcommand_from shell" -s s -l show -d "Print all IPC commands"
complete -c isleap -n "__fish_seen_subcommand_from shell" -s l -l log -d "Print the shell log"
complete -c isleap -n "__fish_seen_subcommand_from shell" -s f -l follow -d "Follow the log"
complete -c isleap -n "__fish_seen_subcommand_from shell" -s t -l lines -r -d "Log lines"
complete -c isleap -n "__fish_seen_subcommand_from shell" -l log-rules -r -d "Logging rules"
complete -c isleap -n "__fish_seen_subcommand_from shell; and test (count (commandline -opc)) -eq 2" -a "$__isleap_shell_ext" -d "Shell subcommand"

complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from drawers; and test (count (commandline -opc)) -eq 3" -a "list toggle open close isOpen" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from drawers; and test (count (commandline -opc)) -eq 4" -a "$__isleap_drawers" -d "Drawer"

complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from mpris; and test (count (commandline -opc)) -eq 3" -a "play pause playPause stop next previous list getActive" -d "MPRIS action"
complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from mpris; and contains -- getActive (commandline -opc)" -a "trackTitle trackArtist trackAlbum position length identity" -d "Field"

complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from wallpaper; and test (count (commandline -opc)) -eq 3" -a "list get set" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from shell; and contains -- set (commandline -opc); and contains -- wallpaper (commandline -opc)" -F

complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from notifs; and test (count (commandline -opc)) -eq 3" -a "count list clear dnd" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from notifs; and contains -- dnd (commandline -opc)" -a "on off toggle status" -d "Do not disturb"

complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from settings; and test (count (commandline -opc)) -eq 3" -a "toggle open close page" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from settings; and contains -- page (commandline -opc)" -a "$__isleap_pages" -d "Settings page"

complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from dashboard; and test (count (commandline -opc)) -eq 3" -a "tab" -d "Dashboard tab"
complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from dashboard; and contains -- tab (commandline -opc)" -a "$__isleap_tabs" -d "Tab"

complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from files; and test (count (commandline -opc)) -eq 3" -a "launch open toggle close count" -d "Action"
complete -c isleap -n "__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from files; and contains -- open (commandline -opc)" -F

# scheme
complete -c isleap -n "__fish_seen_subcommand_from scheme; and test (count (commandline -opc)) -eq 2" -a "list get set" -d "Scheme action"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from list" -s n -l names -d "List scheme names"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from list" -s f -l flavours -d "List scheme flavours"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from list" -s m -l modes -d "List modes"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from list" -s v -l variants -d "List variants"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from get" -s n -l name -d "Scheme name"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from get" -s f -l flavour -d "Scheme flavour"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from get" -s m -l mode -d "Scheme mode"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from get" -s v -l variant -d "Scheme variant"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from set" -l notify -d "Notify on error"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from set" -s r -l random -d "Random scheme"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from set" -f -s n -l name -a "(isleap scheme list -n 2>/dev/null)" -r -d "Scheme name"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from set" -f -s f -l flavour -a "(isleap scheme list -f 2>/dev/null)" -r -d "Flavour"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from set" -f -s m -l mode -a "(isleap scheme list -m 2>/dev/null)" -r -d "Mode"
complete -c isleap -n "__fish_seen_subcommand_from scheme; and __fish_seen_subcommand_from set" -f -s v -l variant -a "(isleap scheme list -v 2>/dev/null)" -r -d "Variant"

# wallpaper
complete -c isleap -n "__fish_seen_subcommand_from wallpaper" -s p -l print -rF -d "Print the scheme for a wallpaper"
complete -c isleap -n "__fish_seen_subcommand_from wallpaper" -s r -l random -rF -d "Switch to a random wallpaper"
complete -c isleap -n "__fish_seen_subcommand_from wallpaper" -s f -l file -rF -d "Wallpaper file"
complete -c isleap -n "__fish_seen_subcommand_from wallpaper" -s n -l no-filter -d "Do not filter by size"
complete -c isleap -n "__fish_seen_subcommand_from wallpaper" -s t -l threshold -r -d "Size threshold"
complete -c isleap -n "__fish_seen_subcommand_from wallpaper" -s N -l no-smart -d "Disable smart mode switching"

# screenshot / record / clipboard / emoji / resizer / brightness
complete -c isleap -n "__fish_seen_subcommand_from screenshot" -s r -l region -d "Capture region"
complete -c isleap -n "__fish_seen_subcommand_from screenshot" -s f -l freeze -d "Freeze while selecting"
complete -c isleap -n "__fish_seen_subcommand_from record" -s r -l region -d "Capture region"
complete -c isleap -n "__fish_seen_subcommand_from record" -s s -l sound -d "Capture sound"
complete -c isleap -n "__fish_seen_subcommand_from record" -s p -l pause -d "Pause/resume recording"
complete -c isleap -n "__fish_seen_subcommand_from record" -s c -l clipboard -d "Copy recording path"
complete -c isleap -n "__fish_seen_subcommand_from clipboard" -s d -l delete -d "Delete from clipboard history"
complete -c isleap -n "__fish_seen_subcommand_from emoji" -s p -l picker -d "Open emoji/glyph picker"
complete -c isleap -n "__fish_seen_subcommand_from emoji" -s f -l fetch -d "Fetch emoji/glyph data"
complete -c isleap -n "__fish_seen_subcommand_from resizer" -s d -l daemon -d "Start daemon"
complete -c isleap -n "__fish_seen_subcommand_from resizer; and test (count (commandline -opc)) -eq 2" -a "pip active" -d "Mode"
complete -c isleap -n "__fish_seen_subcommand_from brightness; and test (count (commandline -opc)) -eq 2" -a "up down" -d "Direction"

# toggle workspaces (from config if available)
complete -c isleap -n "__fish_seen_subcommand_from toggle" -a "$(python3 -c 'import json,os; p=os.path.expanduser("~/.config/isleap-shell/cli.json"); d=json.load(open(p)) if os.path.exists(p) else {}; keys=list((d.get("toggles",{}) or {}).keys()) or ["communication","music","sysmon","todo"]; print(" ".join([*keys,"specialws"]))' 2>/dev/null)" -d "Special workspace"
