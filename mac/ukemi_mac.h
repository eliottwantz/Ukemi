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
