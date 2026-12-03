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
- **Replaces the Group Finder's Dungeons list:** click Find a Group on Dungeons and the radar
  opens in its place.
- **Works while your own group is listed**, when the Group Finder only shows you your applicants.
- **Filters** that the radar remembers: words to hide, words to look for (dungeon short names like
  `cos` or `brh` work), key levels, maximum age, the roles each character can fill.
- **Sort** by key level (highest or lowest first), by newest group, or by score gain.
- **Click a group to sign up.** The groups you applied to stay at the top with their status.
- **Right-click a group** to whisper its leader, hide their groups or cancel your application.
- **A steady list:** between refreshes nothing moves under your mouse; groups taken down are
  greyed out until the next refresh.
- **New groups stand out:** their age turns green after a refresh. Groups with your friends or
  guild mates, and leaders you ignore, are tagged.
- **A minimap button** opens and closes the window.
- **With [Legion Key History](#with-legion-key-history):** the keys that would raise your score
  this week are highlighted, with the gain, and every leader's score is shown.
- In English and French.

## Using it

### Opening the window

Type `/mp` (or `/mpr`), or click the minimap button (a keystone icon). Do it again, or press
Escape, to close it. Drag the window by its title bar to move it, and the minimap button to move it
around the minimap. Untick **Minimap button** in the radar to hide that button.

You can also set key bindings in **Game Menu > Key Bindings > AddOns > Mythic+ Radar**: one opens
and closes the window, the other refreshes the list.

The radar also replaces the Group Finder's list of Dungeons groups (**Premade Groups**). Click
**Find a Group** on **Dungeons**, or open the Group Finder (its key or button) while it was left on
that list, and the radar opens instead. With the radar open, the Group Finder key closes it.

The **Group Finder** button at the top left of the radar opens the Group Finder itself, for the
Dungeon Finder, raids, PvP or to list your own group. Untick **Replace Group Finder** in the radar
to keep the Group Finder's own list: it then has a **Mythic+ Radar** button, next to its title, that
opens the radar in its place. This needs a level 110 character, like the Mythic+ groups.

Tip: the Group Finder key briefly opens the Group Finder (with its sound) before the radar takes its
place. To open the radar directly, give that key to Mythic+ Radar's **Open or close the window**
binding instead, and use the radar's **Group Finder** button when you need the Group Finder.

### Refreshing

The game only lets addons look for groups when you click, so the radar refreshes the first time
you click or scroll its window once 10 seconds have passed. The bottom line counts down and tells
you when a click will refresh it.

The **Refresh** button, `/mp refresh` and the refresh key binding look for groups right away.

The radar waits while the Group Finder or its sign-up window is open, so it never changes what you
are looking at there.

Between refreshes the list keeps its order, so the group under your mouse stays where it is. Groups
that fill up or change are updated in their line; a group taken down is greyed out and marked
`[delisted]` until the next refresh.

### The list

| Column | |
|---|---|
| Key | The keystone level, taken from the group's title (+15), or from a "+15" in its comment. Counts like "LF2M", "1 heal" or "2 chest" don't count as key levels. |
| IO | With Legion Key History: what timing this key adds to your score. |
| Dungeon | The dungeon. |
| Title / comment | The title, then the comment in grey. In front: `[friend]` when friends or guild mates are in the group, `[ignored]` when the leader is on your ignore list (their name is red too), `[auto]` when the group invites you right away. |
| Group | One icon per player (tank, healer, damage) with their class colour under it. Empty icons are free spots. |
| iLvl | The item level the group asks for. In red: more than you have equipped. |
| Leader | The leader (with their score when Legion Key History knows them). |
| Age | How long ago the group was listed. Green: new since the last refresh. |

Hover a group to see everything about it, including who is in it by role and class:

![A group's tooltip](screenshots/tooltip.png)

### Filters

| Filter | |
|---|---|
| Exclude words | Hide groups with a word in their title, comment or dungeon that starts with one of these (separate them with commas or spaces), for example `carry wts boost`. |
| Only with | Show only groups with a word starting with one of these. The dungeon's name and its usual short names count: `cos brh` shows Court of Stars and Black Rook Hold. |
| Hide older than | Hide groups listed more than this many minutes ago. |
| Needs | Tick Tank, Healer and/or DPS to see only the groups with a free spot for one of them. Each character has its own; the first time, your specialization's role is ticked. |
| Sort | Highest key first, lowest key first, newest group first, or (with Legion Key History) biggest score gain first. |
| Keys from ... to | Show only keys between these levels; either box can stay empty. Groups without a key level are hidden while a limit is set. |
| Clear | Empties the words, the key levels, the age limit and the roles. |

### Signing up and the right-click menu

Click a group to open the usual sign-up window. Your applications stay at the top of the list,
whatever your filters, with their status: `[applied]`, `[invited]`, `[declined]`, `[full]`...
If a refresh puts another group under your mouse just as you click, the click is ignored, so you
don't sign up for a group you didn't mean.

Right-click a group to whisper its leader, to hide all their groups, or to cancel your application
to it. The **Hidden leaders** button shows how many leaders you hid; click it to show their groups
again.

![The right-click menu](screenshots/menu.png)

### With Legion Key History

If you also use Legion Key History, the radar shows which keys would raise your score this week:

- **Green line:** timing this key raises your score, even at the last second. The IO column shows
  the smallest gain.
- **Yellow line:** only a fast enough run raises your score. The IO column shows the most you can
  gain; hover the group to see the time to beat.
- **Upgrades only:** shows just the green and yellow groups. The Sort button can also put the
  biggest gains first.

A key that would need a run faster than a +2 chest isn't highlighted; its tooltip still says what it
could add.

Each dungeon counts your best Fortified key and your best Tyrannical key, so groups are compared
with your best run of this week's type. The button at the bottom shows the week the radar uses.
When the game itself says, it can't be changed; otherwise click it to set Fortified or Tyrannical
yourself if it is wrong. A week you set lasts 7 days, or until Legion Key History's file shows a
newer week.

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
Neither its title nor its comment has a key level, so the radar can't tell. It is sorted last, and
hidden while you set a key range.

## Development

The tests run the addon in a mock WoW 7.3.5 client under Lua 5.1:

```
pip install -r tests/requirements.txt
python tests/run.py
```

Pushing a `v*` tag (for example `v1.0.0`) runs them and publishes `MythicPlusRadar.zip` as a
release. What changed in each version: [CHANGELOG.md](CHANGELOG.md).
