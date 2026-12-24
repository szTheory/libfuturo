# Glossary

Engineering and product terms for FuturoPlayer. User-facing copy vocabulary
lives in [docs/ux/glossary.json](docs/ux/glossary.json); this file names the
things the code, the shell and a host talk about. Playstead's terms are
borrowed where they fit, and every divergence is recorded on the term.

**Host**:
Whatever drives the player page: the FuturoPlayer desktop shell, or Playstead.
_Avoid_: Client, embedder; "shell" when the Playstead case is meant.

**Player page**:
The shipped page that owns the picture, the in-game menu, game saves, save
states, input and fullscreen.
_Avoid_: Player (Playstead's Player is its whole experience), frontend, UI.

**Hosted mode**:
The player page running without its launcher, recents, folders or file picker.
The host supplies the game and owns navigation.
_Avoid_: Embedded mode; headless (the picture is still shown).

**Game menu**:
The desktop app's menu-bar menu of gameplay commands: Save State, Restore
State, Reset, Pause.
_Avoid_: In-game menu, system menu.

**In-game menu**:
The player page's own sheet during play, opened with Esc or P.
_Avoid_: Game menu, overlay, pause screen.

**Command**:
A request a host sends to the player page that the page acts on, returning
`{ ok: true, … }` or a typed refusal.
_Avoid_: Hook, callback (those describe an implementation, not the contract).

**Query**:
A host request the page answers without side effects: status, capabilities,
provenance.
_Avoid_: Getter.

**Event**:
An announcement from the player page to its host. Events never ask for
anything; a host that wants to act calls a command.
_Avoid_: Callback, notification (reserved for the OS).

**Game save**:
Progress the game itself keeps: a battery save or a SaveKey. The deck's
"Game save" disclosure exports, imports and deletes it.
_Avoid_: Save state, save slot.

**Quit state**:
The one state captured when you quit a game that can snapshot, held in a
reserved slot and offered as "Restore state from when you quit". It never
loads on its own and is not progress.
_Avoid_: Auto-save (the game writes nothing), autosave slot, backup.

**Save state**:
A snapshot of a running machine, captured on request. It is tied to the exact
game, build, profile and configuration, and is never presented as progress.
_Avoid_: Game save, save file.

**Play again**:
The launcher action that opens the game you last played.
_Avoid_: Continue — Playstead's Continue means returning to a game with saved
progress, independent of how recently it was played.

**Continue** (borrowed from Playstead):
Returning to a game with existing saved progress, independent of recency.
Playstead owns this action; FuturoPlayer does not offer it while it has no
library.

**Favorite** (borrowed from Playstead):
A game the player marked to keep close. Playstead owns favourites as a library
concept; a FuturoPlayer favourite, if added, is a local pin inside one folder,
never a second library.
