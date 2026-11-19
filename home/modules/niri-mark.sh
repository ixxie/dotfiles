# Mark the focused niri workspace with a name so other tools can tell what it
# is for. niri refuses a name another workspace holds, so a second workspace
# gets "<name> 2" and so on. Marks left on empty workspaces are dropped first,
# since a named workspace never disappears on its own.

mark=${1:?usage: niri-mark <name>}

workspaces=$(niri msg --json workspaces 2>/dev/null) || exit 0
windows=$(niri msg --json windows 2>/dev/null) || exit 0

# empty workspaces carrying a stale mark
stale=$(jq -r --arg mark "$mark" --argjson wins "$windows" '
  ([$wins[].workspace_id] | unique) as $used
  | .[]
  | select(.is_focused | not)
  | select((.name // "") | (. == $mark or startswith($mark + " ")))
  | select([.id] | inside($used) | not)
  | .name
' <<<"$workspaces")
while IFS= read -r name; do
  if [ -n "$name" ]; then
    niri msg action unset-workspace-name "$name"
  fi
done <<<"$stale"

focused=$(jq -r '.[] | select(.is_focused) | .name // ""' <<<"$workspaces")
case "$focused" in
  "$mark" | "$mark "*)
    exit 0
    ;;
esac

taken=$(jq -r '.[] | .name // empty' <<<"$workspaces" | grep -vxF -f <(printf '%s\n' "$stale") || true)
name=$mark
n=1
while grep -qxF "$name" <<<"$taken"; do
  n=$((n + 1))
  name="$mark $n"
done
niri msg action set-workspace-name "$name"
