# Changelog

## 1.1.0

- A minimap button opens and closes the window. Drag it around the minimap; untick "Minimap
  button" at the bottom of the radar to hide it.
- Groups with friends or guild mates are tagged `[friend]`, and groups led by someone on your
  ignore list are tagged `[ignored]` with the leader's name in red.
- Shorter tooltips on the window's buttons and boxes.
- The radar replaces the Group Finder's list of Dungeons groups (Premade Groups): Find a Group on
  Dungeons, or opening the Group Finder on that list, opens the radar instead. A "Group Finder"
  button in the radar opens the Group Finder itself. Untick "Replace Group Finder" at the bottom of
  the radar to keep the Group Finder's own list, which then has a "Mythic+ Radar" button to open
  the radar.
  The first time it happens, a chat line says so.
- The list no longer moves between refreshes: groups are updated in their line, and a group taken
  down is greyed out (`[delisted]`) until the next refresh. A click is ignored if a refresh has
  just put another group under the mouse.
- Better key levels: counts like "LF2M", "2/5", "1 heal" or "2 chest" are no longer read as the
  key, and a "+15" in the comment counts when the title has none.
- Word filters match the start of words, take commas or spaces, and also search the dungeon's name
  and its short names (`cos`, `brh`, `hov`...).
- New filter: key levels from ... to ...
- The Needs roles are saved for each character, starting with its specialization's role. (The
  roles ticked in 1.0.0 are reset.)
- The Group column shows the same five spots for every group: tank, healer, then three damage
  dealers. A missing tank or healer leaves its spot empty.
- The right-click menu can cancel your application to a group. Its last item is now "Close".
- Hiding a leader's groups is gone from the right-click menu. Leaders hidden with 1.0.0 show again.
- The item level a group asks for is red when it is above yours.
- With Legion Key History: a new "IO gain first" sort; keys that need a run faster than a +2
  chest are no longer highlighted; when the game says which week it is, the week button can't
  change it, and a week set by hand lapses after 7 days or when Legion Key History's file shows a
  newer week; the leader's score isn't shown twice in the tooltip when Legion Key History adds it
  there itself.
- The window now sits at the same level as the game's other windows instead of always on top.

## 1.0.0

First release.

- Every Mythic+ group from the Group Finder in one window (`/mp` or `/mpr`): key level, dungeon,
  title and comment, the group's makeup by role and class, item level, leader and age.
- Works while your own group is listed.
- Refreshes every 10 seconds when you click or scroll the window, or right away with the Refresh
  button, `/mp refresh` or a key binding.
- Filters: words to exclude, words to require, maximum age, missing roles. Sort by key level or
  newest.
- Click a group to sign up. Your applications stay at the top with their status.
- Right-click a group to whisper the leader or hide their groups.
- Groups listed since the previous refresh have their age in green.
- With Legion Key History: keys that raise your score this week are highlighted, with the gain,
  and each leader's score is shown.
- English and French.
