# Ukemi

A native macOS app for [Jujutsu](https://github.com/jj-vcs/jj) (`jj`), written in
[Blood](https://github.com/anomalyco/blood). *Ukemi* is the art of falling safely.

Open a repository, see its graph and read the diff of a change. Describe changes, make new ones, abandon them,
fetch and push. Drag a change onto another one to rebase or squash it: Ukemi shows what the repository would
look like, conflicts included, and nothing happens until you apply it. Everything but a push can be undone. Drag a
bookmark to move it, the same way. Near its edge the graph scrolls along.

The graph lists the whole history, and older changes come as you scroll. Type a revset to narrow it, or choose in the
settings what it lists by itself.

`⌘K` opens the command palette: everything that can be done now, and any bookmark, change or repository by a few letters.
The menu bar has it all too. The settings have colors, the size of code, rows on one line, what a drop does first, fetching by
itself, and more. Every key can be changed there, and put back one by one or all at once.

Split a change by picking files, hunks or single lines of its diff. They become a new change below it, above it or
beside it, and you see both before you apply it.

Absorb the fixes you made on top into the changes they belong to: each line goes to the earlier change that last
touched it. The preview marks those changes and shows only what each one takes in.

The list of bookmarks makes, moves, renames, deletes, tracks and pushes them. They go on the change that's picked in
the graph beside it.

A diff shows what you did, not only which lines differ. The words that changed are marked, lines that only moved in or out
stay quiet, and code that moved, to another file too, is shown as moved, with a button that goes to its other end. Edits
are kept whole: a function you added isn't cut in two by a brace it shares with the next one. Find text in the diff, and
select and copy it as in any editor, without line numbers or signs.

See a file side by side, as it was and as it is, with all of its lines. Ribbons join each edit's two sides, the words that
changed are marked, and a map shows every edit in the file. The arrows go from edit to edit and from file to file, and
you can split the change from there too, by edit or by line.

Resolve conflicts in three panes: one side, the result, and the other side, each a whole file with its line numbers.
Ribbons join the lines that belong together, the words that changed are marked, and what `jj` merged by itself shows in
blue. The panes scroll together, and a map beside them shows every conflict in the file.

It goes by what each side changed since they parted, not by comparing blocks of text. Where the sides changed different words,
Ukemi offers both in one, for a single conflict or for all of them. Otherwise take a side, several in the order you
like, a whole file, or write the result: lines that can be settled already are. The result is shown right away, every
choice can be taken back, and choices stay when the change is rewritten elsewhere. What you leave open stays in
conflict, and the preview says which changes on top are resolved with it.

Every change keeps its versions: each time it was edited, described, rebased or squashed. Compare one with the version
before it, with the one you have now, or with any other. *Last push* shows what's new since you pushed it. A rebase in
between adds nothing to these diffs, only what you changed yourself does. An earlier version's files can be put back, with
a preview first.

Workspaces give you another folder to work in, with the same changes. The list makes one on the change that's picked, in a
folder next to the repository's, and opens, renames, forgets or removes them. Before a folder is deleted, the edits in it are
recorded, and Ukemi names the files that `jj` doesn't have, since those can't come back. A workspace that went stale is
brought up to date with a button.

A change can end up with several versions at once: edited in two workspaces, here and by someone else, or in two terminals.
`jj` calls it divergent and leaves it to you. *Settle…* lists the versions, how each came to be and what's different between
them. Keep one, combine two, or make one a change of its own. What's on top moves along, with a preview first, and one
undo takes it all back.

The timeline lists every operation. Pick one and the graph shows the repository as it was then, with what's different
now marked. Look around in it, and restore it if that's where you want to be.

It runs the `jj` you installed (0.48 or newer), so your config, aliases and signing apply. Listing the
graph records what changed in your files first, as any `jj` command in a terminal does.

## Run it

You need [mise](https://mise.jdx.dev), which installs Blood, and `jj`.

```sh
mise install
mise run app:dev ~/code/thing   # a development build, on that repository
mise run package                # build/Ukemi.app
```

An app opened from Finder doesn't have your shell's `PATH`. Ukemi looks for `jj` in the usual places and then
asks your login shell. `UKEMI_JJ` overrides that.

## Keys

These are the ones it comes with. *Keyboard shortcuts* in the Help menu shows yours and changes them, apart from `Return`,
`Esc` and the numbers in conflicts.

| Key | Does |
|---|---|
| `⌘K` | Command palette |
| `⌘,` | Settings |
| `⌘+` / `⌘-` / `⌘0` | Larger or smaller code, or its own size |
| `⌘O` | Open a repository |
| `⇧⌘L` | Light or dark. The window follows the Mac until you choose, and the settings can put that back. |
| `⌘R` | Refresh. Coming back to the window does too. |
| `↓` / `↑`, `J` / `K` | Next or previous change |
| `@` | Go to the working copy |
| `D` | Describe the change. `⌘Return` saves, `Esc` drops what you wrote. |
| `N` | New change on top |
| `S` | Split the change: pick what goes to a new one. `Return` in its description previews it, `Esc` stops. |
| `V` | Files side by side, or back to one column. There, `↑` `↓` go to edits, `←` `→` to files, and `Esc` goes back. |
| `H` | Versions of the change. There, `↓` / `↑` go to older and newer ones, and `Esc` closes them. |
| `X` | Settle a divergent change. There, `↓` / `↑` go to its other versions, and `Esc` closes them. |
| `[` / `]` | An older or a newer version, side by side too |
| `⌘F` | Find in the diff. `⌘G` / `⇧⌘G` go to the next hit and the one before. |
| `⌘C` | Copy what's selected. A double click selects a word, a third one the line, and a `⇧` click makes the selection longer. |
| `R` | Resolve the change's conflicts. These keys are for that panel only: |
| `N`, `↑` `↓` | The next open conflict, the one before or after |
| `1` `2` … | Take that side, after those you took already, or leave it out again |
| `←` `→` | Take the left or the right side |
| `V` | Three panes, or a list of the conflicts |
| `C`, `W`, `0` | Combine both sides, write the result, reopen |
| `O` | Show what the sides started from |
| `⌘Z`, `⇧⌘Z` | Take a choice back, and do it again |
| `Return`, `Esc` | Preview what you chose, stop |
| `A` | Absorb the change's lines into the earlier changes that last touched them |
| `E` | Edit the change: it becomes the working copy |
| `T` | Timeline. `↓` / `↑` go to older and newer moments, `Return` restores the one you're at, `Esc` comes back to now. |
| `B` | Bookmarks. Type a name and `Return` puts it on the change; `Esc` closes the list. |
| `W` | Workspaces. Type a name and `Return` makes one on the change; `Esc` closes the list. |
| `⌘⌫` | Abandon the change |
| `⌘Z` / `⇧⌘Z` | Undo or redo the last operation |
| `⇧⌘F` / `⇧⌘P` | Fetch, or see what a push would send |
| `Return` / `Esc` | Yes or no to a preview or a question |
| `Space` / `⇧Space` | Page through the diff |
| `/` | Type a revset. `Return` lists it, `Esc` puts the old one back, and an empty one lists what the settings say: everything, at first. |

## How it changes a repository

- One command at a time runs, and a change is named by its change id, so a commit that was rewritten meanwhile is
  never brought back.
- A preview runs the real command with `--no-integrate-operation` and lists the result with `--at-operation`.
  Applying it runs the command again. `jj op integrate` would add operations of its own, so that one undo isn't
  enough, and can leave divergent changes when something else ran in between.
- The graph lists 300 changes at first, and more when you get near the end. In a preview of such a list, the numbers of
  changes that are new, rewritten or gone are still for the whole repository.
- A push always asks first, and lists what it would send. When there's nothing, it says why.
- Fetching by itself is off until you turn it on in the settings. It waits while you're in the middle of something.
- Applying, undoing and pushing first check that the last operation is still the one you were shown.
- Splitting runs `jj split` with a small script as its diff editor, which writes the lines you picked. The change you split
  keeps its ID, description and bookmarks; what you picked is the new one. If the change was rewritten meanwhile,
  the split is refused and nothing changes.
- Resolving runs `jj diffedit` with a small script that puts the files in place. Conflicts you left open go back exactly
  as `jj` wrote them. A conflict that came from a change below is best resolved there: Ukemi offers to go to it.
- Absorbing is `jj absorb`. Lines that don't clearly belong to one change that you can rewrite stay where they are. A
  change without a description goes away when nothing is left in it.
- Pushing one bookmark names it exactly, and tracks it if it's new. With several remotes you choose which one gets it first.
  A bookmark that was renamed or deleted stays on the
  remote until you push its deletion, so the list keeps it until then.
- When a remote wants a password, a key has a passphrase or a server isn't known yet, `git` and `ssh` ask in a macOS
  dialog. The answer goes straight to them. `core.askPass` or an `SSH_ASKPASS` of your own is used instead if you have one.
- Fetch asks every remote, unless you set `git.fetch`. When one can't be reached, the others are fetched anyway.
- A bookmark that moves backwards or sideways moves, and the bottom bar says so. `jj` 0.48 only warns too.
- Restoring an earlier moment is `jj op restore --what=repo`: changes, bookmarks and your files go back, and what's known
  of the remotes stays, so the next push compares with what's really there. If a push signed your commits, the ones from
  before it aren't signed, so they differ from those on the remote. One undo takes a restore back.
- Versions come from `jj evolog`, and are compared with `jj interdiff`, which leaves out what a rebase brought in.
  Putting back a version's files is `jj restore --from`. The description stays, and changes on top are rebased.
- Undo is `jj undo`. When it would take back edits to your files, Ukemi asks first. It doesn't undo a push.
  `jj` refuses to undo what was done in another workspace, so Ukemi says what it was and asks. Making a workspace is two
  operations, and one Undo takes back both. Its folder stays.
  It can't undo renaming a workspace, because the name is also kept in its folder: rename it again instead.
- Removing a workspace is `jj workspace remove`. Forgetting one leaves its folder alone.
- When a workspace is updated while it has edits that weren't recorded, `jj` keeps those as another version of the same
  change. Ukemi says so when it happens.
- Settling a divergent change takes several `jj` commands. Each carries a setting that `jj` ignores, `ukemi.group`, so that Undo
  and Redo treat them as one, here only: `jj undo` in a terminal takes back one step. If one fails, those before it are undone.
- Combining two versions is a three-way merge from the version both came from, so what they share stays and doesn't conflict.
  Without such a version here, as when the other one came from a remote, it starts from their parents.
- Changes on top that are the same on both sides become one. Others move over. Bookmarks and workspaces go to the version that
  stays; other workspaces are stale until they're updated.
- `jj` can't undo joining two operations that ran at the same time. The timeline can go back to before that.

## Work on it

`mise run verify` checks, tests and lints. The tests in `src/jj_tests.blood` run the real `jj` in temporary
repositories. `mise run shots FOLDER [REVSET]` draws the app off screen into `build/shots`, and
`mise run shots:light` does it in light colors. Colors are written as they are in a dark window; `src/theme.blood` has the
light one for each.

The icon is `assets/AppIcon.icon`, which Icon Composer opens. Packaging builds it with Xcode's `actool`, so that takes
Xcode 26 or later.

| File | Has |
|---|---|
| `src/jj.blood` | Every `jj` command, and reading what it answers |
| `src/graph.blood` | Which lane each line of the graph runs in |
| `src/patch.blood` | Reading a diff, pairing its lines and finding what moved |
| `src/tidy.blood` | Making a diff's edits follow the code |
| `src/text.blood` | Selecting text and finding it |
| `src/cut.blood` | What's picked for a split, and the script that does it |
| `src/merge.blood` | Combining two edits word by word, and what one side changed |
| `src/mend.blood`, `src/solve.blood`, `src/solve_view.blood` | Reading and writing conflicts, what's chosen, and the panel |
| `src/weave.blood` | Lining up both sides with the merged file, and whose change each line is |
| `src/panes.blood`, `src/panes_view.blood` | The three panes: their rows, scrolling, ribbons and map |
| `src/twin.blood`, `src/twin_view.blood` | A file side by side, on the same panes |
| `src/edit.blood`, `src/box_view.blood` | The text box for descriptions and results |
| `src/marks.blood`, `src/marks_view.blood` | Bookmarks, and the list of them |
| `src/ages.blood`, `src/ages_view.blood` | Versions of a change |
| `src/spaces.blood`, `src/spaces_view.blood` | Workspaces, and the list of them |
| `src/rifts.blood`, `src/rifts_view.blood` | Settling divergent changes, and steps that are undone together |
| `src/times_view.blood` | The timeline |
| `src/keys.blood` | Every command with its name and keys, and changing those |
| `src/palette.blood`, `src/menus.blood` | What the palette and the menu bar offer |
| `src/prefs.blood`, `src/prefs_view.blood` | The settings, and their two pages |
| `src/sheets_view.blood` | What opens over the window: the palette, a push and the question for a key |
| `mac/ukemi_mac.m` | The menu bar, the About panel, and whether the Mac is light or dark |
| `src/state.blood` | The state, and what each message does to it |
| `src/*_view.blood`, `src/view.blood`, `src/look.blood` | Drawing |
| `src/main.blood` | The window, the workers and the disk |
