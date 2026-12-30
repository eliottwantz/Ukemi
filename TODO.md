# To test

Paths that work as far as the tests go, or were never tried. Take one off once it's been seen working in the app.

## Only covered by automated tests, not seen in the real window

- [ ] Refresh when you come back to the window
- [ ] Copying what's selected, and selecting text in the panes for conflicts
- [ ] Triple clicks on text
- [ ] The list of files going away side by side, in a window under 1100 points
- [ ] Absorbing from a merge, and restoring a moment from before joined operations
- [ ] The window following the Mac when it turns light or dark while Ukemi is open
- [ ] ⇧⌘L going back from light to dark, and the buttons for the colors on the first page

## Never tried

- [ ] VoiceOver. Only the accessibility tree and clicks sent through it were checked.
- [ ] Choosing a valid repository in the Open panel. The panel opened, and a folder without one gave its error.
- [ ] An SSH key with a passphrase, and a security key: their questions are tested only as text
- [ ] More than three remotes that lack a bookmark, in a narrow window

## Known limits

- A push asks a remote twice, for the preview and for the push itself. Without a keychain for `git` or an SSH agent, so do its questions.
- After you say no to one remote's question, a fetch of several remotes doesn't ask anything for the others.
- A preview takes as long as `jj` does: about 2 seconds with 200 changes to rewrite, and 40 with 5,800.
- `jj` can't undo renaming a workspace. Going back in the timeline past that makes it lose track of the folder; the preview warns.
- A drag doesn't scroll the graph, so both changes must be in sight.
- The timeline lists the last 1000 operations, and shows a moment only if your revset worked then.
- Dragging over lines to split them works in one column only.
- Side by side, ⌘F looks through the file that's open. In the panes for conflicts there's no search.
- A version's files can be put back only if it had the same parents as the change has now.
- A new workspace goes in a folder next to the repository's. To put it elsewhere, use `jj workspace add`.
- The list doesn't say which other workspaces are stale or have edits that aren't recorded. Opening one does.
- With `snapshot.auto-update-stale` on, `jj` updates a stale workspace by itself, and Ukemi can't say that it did.
- A change shows its last 500 versions.
- Settling is undone as one thing only here: in a terminal it's several operations.
- One Undo can't go back past two operations that ran at the same time. The timeline can.
- A version that's on top of another version of the same change can only get its own ID.
- An image that changed is only said to be binary, and a submodule only that it's one.
- A file whose whole diff is over 32 MB shows only what's around its edits side by side.
- The three panes need a text conflict with two sides. Anything else gets the list.
- Whole sides are read for the first 60 files in conflict. The panes of the others show no lines `jj` merged by itself.
- In the panes, only the conflicts can be written to, not the lines between them.
- Conflicts between links or folders have to be resolved in a terminal.
- When only whether a file is executable is in conflict, that has to be settled with `jj file chmod`.
- Edits that touch each other aren't combined, and neither are texts of which a side kept less than half.
- An absorb takes the whole change. To absorb only some lines, split them off first.
- Dragging over lines to split them doesn't scroll the diff.
- A change in conflict, or with a diff too large to show whole, can't be split.
- A bookmark can't be dragged in the graph.
