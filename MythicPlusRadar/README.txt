MYTHIC+ RADAR  -  version 1.0.0
For World of Warcraft: Legion (7.3.5)
===============================================================================

Every Mythic+ group listed in the Group Finder, in one window, kept up to date
while you play. Filter the list your way and sign up with one click.

It also works while your own group is listed, when the normal Group Finder only
shows you your applicants.

Latest version:
  https://github.com/napnapnapnap/MythicPlusRadar/releases/latest/download/MythicPlusRadar.zip
More about it (with pictures):
  https://github.com/napnapnapnap/MythicPlusRadar


INSTALLING
----------
1. Close the game.
2. Unzip the "MythicPlusRadar" folder into:
       World of Warcraft\Interface\AddOns
   (If you are updating, replace the old folder.)
3. Start the game and make sure "Mythic+ Radar" is ticked in the AddOns list
   on the character screen.


OPENING THE WINDOW
------------------
Type /mp (or /mpr) in the chat box. Type it again, or press Escape, to close
it. Drag the window by its title bar to move it; it remembers where you left
it.

The minimap button (a keystone icon) opens and closes it too. Drag the button
to move it around the minimap. Untick "Minimap button" in the radar to hide
it.

You can also give it keys: Game Menu > Key Bindings > AddOns > Mythic+ Radar
has one to open or close the window and one to refresh the list.

The radar also replaces the Group Finder's list of Dungeons groups (Premade
Groups). Click Find a Group on Dungeons, or open the Group Finder (its key or
button) while it was left on that list, and the radar opens instead. With the
radar open, the Group Finder key closes it.

The "Group Finder" button at the top left of the radar opens the Group Finder
itself, for the Dungeon Finder, raids, PvP or to list your own group. Untick
"Replace Group Finder" in the radar to keep the Group Finder's own list: it
then has a "Mythic+ Radar" button, next to its title, that opens the radar in
its place. This needs a level 110 character, like the Mythic+ groups.

Tip: the Group Finder key briefly opens the Group Finder (with its sound)
before the radar takes its place. To open the radar directly, give that key
to Mythic+ Radar's "Open or close the window" binding instead, and use the
radar's Group Finder button when you need the Group Finder.


THE LIST
--------
Each line is one group:

  Key        The keystone level, taken from the group's title (for example
             +15), or from a "+15" in its comment. Counts like "LF2M",
             "1 heal" or "2 chest" are not taken for key levels.
  IO         Only with Legion Key History, see below.
  Dungeon    The dungeon.
  Title      The group's title, then its comment in grey. In front of it:
             [friend]   friends or guild mates are in the group;
             [ignored]  the leader is on your ignore list (their name
                        is red too);
             [auto]     the group invites people right away.
  Group      Who is already in: one icon per player (tank, healer, damage)
             with a bar in that player's class colour under it.
             Empty icons are free spots.
  iLvl       The item level the group asks for. In red: more than you have
             equipped.
  Leader     The group leader ("?" until the game knows the name). With
             Legion Key History, their score comes first.
  Age        How long ago the group was listed. In green: new since the
             last refresh.

Hover a group to see all its details: comment, voice chat, leader, and who is
in it, by role and class, for example:

  Tank: Paladin
  Healer: open
  Damage: Mage x2, 1 open


REFRESHING
----------
While the window is open, the list can refresh every 10 seconds. The game only
lets addons look for groups when you click, so once the 10 seconds are up the
list refreshes the next time you click or scroll anywhere on the window. The
bottom line counts down and tells you when a click will refresh it.

The Refresh button, "/mp refresh" and the refresh key look for groups straight
away, at any time.

Untick "Auto-refresh" if you only want to refresh yourself.

The radar waits ("Paused") while the Group Finder or its sign-up window is open,
so it never changes what you are looking at there.

Between refreshes the list keeps its order, so the group under your mouse
stays where it is. Groups that fill up or change are updated in their line;
a group taken down is greyed out and marked [delisted] until the next
refresh. After a refresh, the groups listed since the previous one have their
age in green.


FILTERS
-------
All filters apply at once, and the radar remembers them.

  Exclude words     Hide groups with a word in their title, comment or
                    dungeon that starts with one of these. Separate them with
                    commas or spaces.
                    Example:  carry wts boost
  Only with         Show only groups with a word starting with one of these.
                    The dungeon's name and its usual short names count, so
                    "cos brh" shows Court of Stars and Black Rook Hold.
  Hide older than   Hide groups listed more than this many minutes ago.
  Needs             Tick Tank, Healer and/or DPS to see only the groups with a
                    free spot for one of the roles you ticked. Each character
                    has its own; the first time, your specialization's role
                    is ticked.
  Sort              Click to switch between: highest key first, lowest key
                    first, newest group first and, with Legion Key History,
                    biggest score gain first. When sorting by key, groups
                    without a key level come last.
  Keys from ... to  Show only keys between these levels. Either box can stay
                    empty. While a limit is set, groups without a key level
                    are hidden.
  Clear             Empties the words, the key levels, the age limit and the
                    roles.

Leave a box empty, or untick every role, to switch that filter off.


SIGNING UP
----------
Click a group to open the usual sign-up window, where you pick your roles and
can add a note.

Groups you applied to stay at the top of the list, whatever your filters, with
their status in front of the title: [applied], [invited], [declined], [full],
[expired]...

You can't sign up while your own group is listed, or when you are in a group
but not its leader.

Right-click a group to whisper its leader, to hide all their groups, or to
cancel your application to it. The "Hidden leaders" button shows how many
leaders you hid; click it to show their groups again, one leader or all.

If a refresh puts another group under your mouse just as you click, the
click is ignored (for half a second), so you don't sign up for a group you
didn't mean.


WITH LEGION KEY HISTORY (optional)
----------------------------------
If you also use the Legion Key History addon, the radar shows which keys would
raise your score this week:

  Green line   Timing this key raises your score, even at the last second.
               The IO column shows the smallest gain.
  Yellow line  Only a fast enough run raises your score. The IO column shows
               the most you can gain, in brackets. Hover the group to see the
               time you need to beat.

A key that would need a run faster than a +2 chest isn't highlighted; its
tooltip still says what it could add.

The Leader column and the tooltip also show the leader's score.

The score counts your best Fortified and your best Tyrannical key in each
dungeon, so each group is compared with your best run of this week's type.
The button at the bottom shows the week the radar is using. When the game
itself says, the button can't be changed. Otherwise, if it is wrong, click it
to choose Fortified or Tyrannical yourself (click again to go back to
automatic). A week you choose lasts 7 days, or until Legion Key History's
file shows a newer week.

Tick "Upgrades only" to see only the green and yellow groups. The Sort button
can also put the biggest gains first.

Karazhan, Cathedral of Eternal Night and Seat of the Triumvirate don't count
for the score, so they are never highlighted.


LANGUAGE
--------
The radar speaks English and French: it follows your game's language.


QUESTIONS
---------
The list is empty.
  Mythic+ groups only show to level 110 characters; the window says so when
  you are below. Otherwise there may simply be no Mythic+ group listed right
  now: click Refresh to check again.

The list emptied after I used the Group Finder.
  The Group Finder and the radar share the same search. Close the Group Finder
  and click the radar window: it looks for Mythic+ groups again.

Why doesn't the list refresh on its own while I don't touch it?
  The game doesn't allow addons to look for groups by themselves. A click or a
  scroll on the window is enough, or the refresh key.

A group shows "-" as its key.
  Neither its title nor its comment has a key level in it, so the radar can't
  tell. It is sorted last, and hidden while you set a key range.
