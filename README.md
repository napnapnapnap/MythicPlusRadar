# Mythic+ Radar

Every Mythic+ group from the Group Finder in one window, kept up to date while you play.
For World of Warcraft: Legion 7.3.5 (Tauri).

**[Download Mythic+ Radar](https://github.com/napnapnapnap/MythicPlusRadar/releases/latest/download/MythicPlusRadar.zip)**

Unzip it into `World of Warcraft\Interface\AddOns` (the zip already contains the `MythicPlusRadar`
folder), restart the game, then type `/mp`.

![The Mythic+ Radar window](screenshots/window.png)

## What it does

- **Every Mythic+ group in one list:** key level, dungeon, title and comment, who is already in
  the group (role and class), item level, leader and age.
- **Works while your own group is listed**, when the Group Finder only shows you your applicants.
- **Filters** that the radar remembers: words to hide, words to look for, maximum age, the roles
  you can fill.
- **Sort** by key level (highest or lowest first) or by newest group.
- **Click a group to sign up.** The groups you applied to stay at the top with their status.
- **Right-click a group** to whisper its leader or hide their groups.
- **An alert** (a sound and a flash of the game's taskbar icon) when new groups that match your
  filters show up.
- **With [Legion Key History](#with-legion-key-history):** the keys that would raise your score
  this week are highlighted, with the gain, and every leader's score is shown.
- In English and French.

## Using it

### Opening the window

Type `/mp` (or `/mpr`). Type it again, or press Escape, to close it. Drag the window by its title
bar to move it.

You can also set key bindings in **Game Menu > Key Bindings > AddOns > Mythic+ Radar**: one opens
and closes the window, the other refreshes the list.

### Refreshing

The game only lets addons look for groups when you click, so the radar refreshes the first time
you click or scroll its window once 10 seconds have passed. The bottom line counts down and tells
you when a click will refresh it.

The **Refresh** button, `/mp refresh` and the refresh key binding look for groups right away.

The radar waits while the Group Finder or its sign-up window is open, so it never changes what you
are looking at there. Groups that fill up or disappear are updated on their own, even between
refreshes.

### The list

| Column | |
|---|---|
| Key | The keystone level, taken from the group's title (+15). |
| IO | With Legion Key History: what timing this key adds to your score. |
| Dungeon | The dungeon. |
| Title / comment | The title, then the comment in grey. `[auto]` groups invite you right away. |
| Group | One icon per player (tank, healer, damage) with their class colour under it. Empty icons are free spots. |
| iLvl | The item level the group asks for. |
| Leader | The leader (with their score when Legion Key History knows them). |
| Age | How long ago the group was listed. Green: new since the last refresh. |

Hover a group to see everything about it, including who is in it by role and class:

![A group's tooltip](screenshots/tooltip.png)

### Filters

| Filter | |
|---|---|
| Exclude words | Hide groups whose title or comment contains any of these words (separate them with commas), for example `carry, wts, boost`. |
| Only with | Show only groups that contain at least one of these words, for example `cos, court`. |
| Hide older than | Hide groups listed more than this many minutes ago. |
| Needs | Tick Tank, Healer and/or DPS to see only the groups with a free spot for one of them. |
| Sort | Highest key first, lowest key first, or newest group first. |
| Clear | Empties the words, the age limit, the roles and the hidden leaders. |
| Alert | The sound and flash for new groups. |

### Signing up and the right-click menu

Click a group to open the usual sign-up window. Your applications stay at the top of the list,
whatever your filters, with their status: `[applied]`, `[invited]`, `[declined]`, `[full]`...

Right-click a group to whisper its leader, or to hide all their groups (the Clear button shows
them again).

![The right-click menu](screenshots/menu.png)

### With Legion Key History

If you also use Legion Key History, the radar shows which keys would raise your score this week:

- **Green line:** timing this key raises your score, even at the last second. The IO column shows
  the smallest gain.
- **Yellow line:** only a fast enough run raises your score. The IO column shows the most you can
  gain; hover the group to see the time to beat.
- **Upgrades only:** shows just the green and yellow groups.

Each dungeon counts your best Fortified key and your best Tyrannical key, so groups are compared
with your best run of this week's type. The button at the bottom shows the week the radar uses;
click it to set Fortified or Tyrannical yourself if it is wrong.

Karazhan, Cathedral of Eternal Night and Seat of the Triumvirate don't count for the score, so they
are never highlighted.

![Groups that raise your score](screenshots/upgrades.png)

## Questions

**The list is empty.**
Mythic+ groups only show to level 110 characters (the window tells you when you are below).
Otherwise there may be no Mythic+ group listed right now: click Refresh to check again.

**The list emptied after I used the Group Finder.**
The Group Finder and the radar share the same search. Close the Group Finder and click the radar
window: it looks for Mythic+ groups again.

**Why doesn't the list refresh while I don't touch it?**
The game doesn't allow addons to look for groups on their own. A click or a scroll on the window
is enough, or a key binding.

**A group shows "-" as its key.**
Its title has no key level, so the radar can't tell. It is sorted last.

## Development

The tests run the addon in a mock WoW 7.3.5 client under Lua 5.1:

```
pip install -r tests/requirements.txt
python tests/run.py
```

Pushing a `v*` tag (for example `v1.0.0`) runs them and publishes `MythicPlusRadar.zip` as a
release. What changed in each version: [CHANGELOG.md](CHANGELOG.md).
