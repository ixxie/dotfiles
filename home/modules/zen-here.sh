# Open URLs in the Zen window on the focused niri workspace: the one nearest
# the window the link came from, ties going right. Firefox hands a remote
# open to its last-focused window and Wayland gives it no notion of
# workspaces, so the compositor picks the window and hands it focus first.
# Which space the link lands in is Zen's own routing.

if [ "$#" -eq 0 ]; then
  exec zen-beta --name zen-beta
fi

workspace=$(niri msg --json workspaces | jq '.[] | select(.is_focused) | .id')

target=$(niri msg --json windows | jq -r --argjson ws "${workspace:-null}" '
  def col: .layout.pos_in_scrolling_layout[0]? // null;
  def row: .layout.pos_in_scrolling_layout[1]? // null;
  def px: .layout.tile_pos_in_workspace_view[0]? // null;
  (first(.[] | select(.is_focused)) // null) as $origin
  | [ .[]
      | select(.workspace_id == $ws)
      | select((.app_id // "") | startswith("zen"))
      | select(.id != $origin.id)
    ]
  | map(
      if col != null and ($origin | col) != null then
        . + {
          rank: 0,
          dist: ((col - ($origin | col)) | fabs),
          side: (if col > ($origin | col) then 0 else 1 end),
          stack: ((row - ($origin | row)) | fabs)
        }
      elif px != null and ($origin | px) != null then
        . + {
          rank: 1,
          dist: ((px - ($origin | px)) | fabs),
          side: (if px > ($origin | px) then 0 else 1 end),
          stack: 0
        }
      else
        . + {rank: 2, dist: 0, side: 1, stack: 0}
      end)
  | sort_by(.rank, .dist, .side, .stack)
  | first // empty
  | .id
')

if [ -z "$target" ]; then
  exec zen-beta --name zen-beta --new-window "$@"
fi

niri msg action focus-window --id "$target"
# Firefox must register the focus change before the remote open reaches it
for _ in $(seq 20); do
  if [ "$(niri msg --json focused-window | jq '.id')" = "$target" ]; then
    break
  fi
  sleep 0.01
done
exec zen-beta --name zen-beta "$@"
