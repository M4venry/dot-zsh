#!/bin/sh
# Claude Code status line: Orca's status line output (if any) on the left,
# "model · effort" right-aligned.
input=$(cat)

# Orca reads the status line JSON; keep feeding it, and keep whatever it prints.
left=
orca="$HOME/.orca/agent-hooks/claude-statusline.sh"
if [ -n "${ORCA_PANE_KEY-}${ORCA_AGENT_PANE-}" ] && [ -f "$orca" ] && [ -r "$orca" ] && [ -x "$orca" ]; then
  left=$(printf '%s' "$input" | /bin/sh "$orca" 2>/dev/null)
fi

model=$(printf '%s' "$input" | jq -r '.model.display_name // empty' 2>/dev/null)
effort=$(printf '%s' "$input" | jq -r '.effort.level // empty' 2>/dev/null)
if [ -z "$effort" ]; then
  id=$(printf '%s' "$input" | jq -r '.model.id // empty' 2>/dev/null)
  effort=$(jq -r --arg id "${id%\[*}" '.modelSettings[$id].effortLevel // .effortLevel // empty' "$HOME/.claude/settings.json" 2>/dev/null)
fi

label=$model
if [ -n "$effort" ]; then
  label="${label:+$label · }$effort"
fi
if [ -z "$label" ]; then
  [ -n "$left" ] && printf '%s\n' "$left"
  exit 0
fi

# Terminal width: COLUMNS, else the terminal of the nearest ancestor that has one.
cols=${COLUMNS-}
if [ -z "$cols" ]; then
  pid=$PPID
  while [ "${pid:-0}" -gt 1 ]; do
    tty=$(ps -o tty= -p "$pid" | tr -d ' ')
    case $tty in
      ttys*) cols=$(stty size 2>/dev/null <"/dev/$tty" | cut -d' ' -f2); break ;;
    esac
    pid=$(ps -o ppid= -p "$pid" | tr -d ' ')
  done
fi
case $cols in ''|*[!0-9]*) cols=0 ;; esac

# Visible length in characters, not bytes, with colour codes removed.
esc=$(printf '\033')
left_len=$(printf '%s\n' "$left" | tail -n 1 | tr -d '\n' | sed "s/${esc}\[[0-9;]*m//g" | jq -Rs 'length')
label_len=$(printf '%s' "$label" | jq -Rs 'length')

# Free columns kept on the right so the line neither wraps nor gets cut.
margin=6
pad=$((cols - margin - ${left_len:-0} - ${label_len:-0}))
min=0
[ -n "$left" ] && min=1
[ "$pad" -lt "$min" ] && pad=$min

# The leading reset code stops Claude Code from trimming the padding away.
[ -z "$left" ] && printf '\033[0m'
printf '%s%*s%s\n' "$left" "$pad" '' "$label"
