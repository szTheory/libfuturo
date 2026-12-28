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

**Quick controls**:
The temporary controls around the game picture that can appear while play continues.
_Avoid_: In-game menu, overlay.

**In-game menu**:
The player page’s controls for a paused game, reached with Escape, Pause or the controller’s Home button.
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

## Launcher previews

**Gameplay preview**:
A short video that plays after a game card stays highlighted. Its sound follows
the player's preview preference.
_Avoid_: Save state, replay.

**Rolling preview**:
A recent stretch of gameplay captured during a session. FuturoPlayer can
select a lively moment from the session for the launcher.
_Avoid_: Startup clip.

**Startup clip**:
An early gameplay clip used until a rolling preview is available.

**Downloaded video**:
A gameplay preview supplied by a media catalog or an existing media collection.
_Avoid_: Personal clip.

**Personal clip**:
A gameplay preview from the player's own session, either a rolling preview
or a startup clip.

**Preview gallery**:
The collection of personal clips, downloaded videos, title screens, screenshots
and box art available from a single game card.

**Launcher position**:
The current view, filter, selected game and scroll position. Returning from a
game's options, controls or a failed launch takes the player back to this spot.

**Active game**:
The game still open when the player returns Home. Its card appears first and
offers Resume.
_Avoid_: Most recent game.

**Action notification**:
Brief feedback about a screenshot, favorite, save or volume change. The newest
action replaces the previous notification.
_Avoid_: Recording indicator, save error.

**Save warning**:
A persistent notice that a save failed. It stays visible during other actions
until the player dismisses it or a retry succeeds.

**Recording indicator**:
The ongoing signal that the player is recording a video. It stays visible
throughout recording, including when an action notification appears.

## Game progress

**Game save**:
Progress the game itself writes to persistent media.
_Avoid_: Save state.

**Save state**:
A captured moment that can restore the running game on a compatible emulator.
_Avoid_: Game save, gameplay preview.

**Autosave**:
The save state FuturoPlayer records automatically when the player quits a game.
_Avoid_: Manual slot.

**Resume state**:
The newest compatible save state offered when launching a game, whether
automatic or manual.
