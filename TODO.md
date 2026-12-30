# To test

Paths that work as far as the tests go, or were never tried. Take one off once it's been seen working in the app.

## Only covered by automated tests, not seen in the real window

- [ ] Undo when it would take back edits to files: the question, and both answers
- [ ] The Redo button
- [ ] The Edit button
- [ ] Refresh when you come back to the window
- [ ] A bookmark in conflict, and settling it by moving it
- [ ] "Something else happened first", for an apply, an undo and a push
- [ ] The shortened error when a remote can't be reached
- [ ] Splitting off part of a new file, a deleted file and a renamed one
- [ ] The note when the change you're splitting was rewritten elsewhere

- [ ] Resolving conflicts with more than two sides, or in files with Windows line ends
- [ ] The keys for conflicts, `←` `→` and `V` among them, and ⌘↩ in the box for a result
- [ ] The keys side by side, and its list of files going away in a window under 1100 points
- [ ] A click on the map of a file
- [ ] Copying what's selected, and selecting text in the panes for conflicts
- [ ] Double and triple clicks on text
- [ ] Renaming and forgetting a workspace
- [ ] A divergent change with three versions, with one from a remote, and one that another workspace is on
- [ ] The `X` key, and going through versions with the arrows
- [ ] ⌘G and ⇧⌘G, and the keys for versions
- [ ] The three panes giving way to the list in a narrow window

## Never tried

- [ ] VoiceOver. Only the accessibility tree and clicks sent through it were checked.
- [ ] Choosing a valid repository in the Open panel. The panel opened, and a folder without one gave its error.
- [ ] Previews of a drag in a very large repository
- [ ] A graph of thousands of changes
- [ ] A remote that wants a password, or an SSH host that isn't known yet: there's no terminal to answer in
- [ ] The timeline with several workspaces, or with operations that ran at the same time
- [ ] Restoring a moment with a conflict in the working copy
- [ ] Splitting a merge
- [ ] Versions of a merge, of a divergent change, or of a change with a version in conflict
- [ ] Absorbing from a merge, or from a change in conflict
- [ ] An absorb into changes that the revset leaves out: they count, but aren't in the graph
- [ ] Splitting a change with a symlink, a submodule or a binary file
- [ ] Splitting that leaves a conflict further up
- [ ] More than three remotes that lack a bookmark, in a narrow window

## Known limits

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
- An image that changed is only said to be binary.
- A file whose whole diff is over 32 MB shows only what's around its edits side by side.
- The three panes need a text conflict with two sides and a window at least 860 points wide. Anything else gets the list.
- Whole sides are read for the first 60 files in conflict. The panes of the others show no lines `jj` merged by itself.
- In the panes, only the conflicts can be written to, not the lines between them.
- Conflicts between links or folders have to be resolved in a terminal.
- When only whether a file is executable is in conflict, that has to be settled with `jj file chmod`.
- Edits that touch each other aren't combined, and neither are texts of which a side kept less than half.
- An absorb takes the whole change. To absorb only some lines, split them off first.
- Dragging over lines to split them doesn't scroll the diff.
- A change in conflict, or with a diff too large to show whole, can't be split.
- A bookmark can't be dragged in the graph.
- There's no light theme and no app icon.
