#pragma once
#include <stddef.h>
#include <stdint.h>

// A file descriptor that has something to read whenever the Mac turns light or dark, or something
// is chosen in the menu bar. -1 if that failed.
int32_t uk_look_start(void);
// Forgets what was there to read.
void uk_look_drain(void);
// Gives it something to read, from any thread.
void uk_poke(void);
// 1 while the Mac is light.
uint32_t uk_look_light(void);
// Fills the menu bar with what `State.write_bar` wrote.
void uk_menus(const uint8_t *text, size_t n);
// Shows a menu where the pointer is, with what `State.write_pop` wrote.
void uk_pop(const uint8_t *text, size_t n, uint32_t light);
// 1 while one of the menus is open. They stay as they are until it closes.
uint32_t uk_menu_open(void);
// The item that was chosen since the last time, or -1.
int32_t uk_chosen(void);
// 1 if an app opens oxblood:// links, and it's Oxblood.
uint32_t uk_has_oxblood(void);
// Opens `link` in Oxblood and returns 1, or returns 0 if it isn't there. If it can't after all, the browser gets `url`.
uint32_t uk_open_oxblood(const uint8_t *link, size_t link_n, const uint8_t *url, size_t url_n);
// Keeps where the window is and its size in the file at `path`, and puts the window there when it opens. Returns the
// size it had the last time, its width in the upper 32 bits and its height in the lower, or 0.
uint64_t uk_window_keep(const uint8_t *path, size_t n);
// Writes that down now, before the app quits.
void uk_window_save(void);
// Watches the repository in the folder at `path`, or nothing if that's empty. There's something to read when its files,
// its operations or its branches in Git change.
void uk_watch(const uint8_t *path, size_t n);
// The folders in it that changed since the last time, one on each line: "." for its own, "@" for what isn't files.
// Returns how much it wrote.
uint64_t uk_watched(uint8_t *out, size_t room);
// 0 while nothing of the window can be seen.
uint32_t uk_in_sight(void);
// 2 while Shift is held, or 1 for Command.
uint32_t uk_held(void);

// Starts Sparkle, if the app is packed with it. 1 when it's on, so this copy can update itself. In `ukemi_sparkle.m`.
uint32_t uk_updates_start(void);
// Looks for an update, in Sparkle's window.
void uk_updates_look(void);
// Whether it looks by itself, and whether a restart has to wait. One that waited goes on once it doesn't.
void uk_updates_set(uint32_t looks, uint32_t busy);
// Whether you asked for a restart that has to wait. Taking it forgets it.
uint32_t uk_updates_wait(void);
