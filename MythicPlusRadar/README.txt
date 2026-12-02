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

You can also give it keys: Game Menu > Key Bindings > AddOns > Mythic+ Radar
has one to open or close the window and one to refresh the list.


THE LIST
--------
Each line is one group:

  Key        The keystone level, taken from the group's title (for example +15).
  IO         Only with Legion Key History, see below.
  Dungeon    The dungeon.
  Title      The group's title, then its comment in grey.
             [auto] means the group invites people right away.
  Group      Who is already in: one icon per player (tank, healer, damage)
             with a bar in that player's class colour under it.
             Empty icons are free spots.
  iLvl       The item level the group asks for.
  Leader     The group leader ("?" until the game knows the name). With
             Legion Key History, their score comes first.
  Age        How long ago the group was listed. In green: new since the
             last refresh.

Groups with your friends or guild mates in them have their title in blue.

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

Groups that fill up, change or disappear are updated on their own, even
between refreshes.

ALERT: when "Alert" is ticked, a refresh that finds new groups matching your
filters plays a sound and flashes the game's icon in your taskbar.


FILTERS
-------
All filters apply at once, and the radar remembers them.

  Exclude words     Hide groups whose title or comment contains any of these
                    words. Separate several words with commas.
                    Example:  carry, wts, boost
  Only with         Show only groups that contain at least one of these words.
                    Example:  cos, court
  Hide older than   Hide groups listed more than this many minutes ago.
  Needs             Tick Tank, Healer and/or DPS to see only the groups with a
                    free spot for one of the roles you ticked.
  Sort              Click to switch between: highest key first, lowest key
                    first, newest group first. When sorting by key, groups
                    without a level in their title come last.
  Clear             Empties the words, the age limit, the roles and the hidden
                    leaders.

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

Right-click a group to whisper its leader, or to hide all their groups. Clear
shows hidden groups again.


WITH LEGION KEY HISTORY (optional)
----------------------------------
If you also use the Legion Key History addon, the radar shows which keys would
raise your score this week:

  Green line   Timing this key raises your score, even at the last second.
               The IO column shows the smallest gain.
  Yellow line  Only a fast enough run raises your score. The IO column shows
               the most you can gain, in brackets. Hover the group to see the
               time you need to beat.

The Leader column and the tooltip also show the leader's score.

The score counts your best Fortified and your best Tyrannical key in each
dungeon, so each group is compared with your best run of this week's type.
The button at the bottom shows the week the radar is using. If it is wrong,
click it to choose Fortified or Tyrannical yourself (click again to go back to
automatic).

Tick "Upgrades only" to see only the green and yellow groups.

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
  Its title has no key level in it, so the radar can't tell. It is sorted last.
