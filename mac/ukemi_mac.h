#pragma once
#include <stdint.h>

// A file descriptor that has something to read whenever the Mac turns light or dark, or -1.
int32_t uk_look_start(void);
// Forgets what was there to read.
void uk_look_drain(void);
// 1 while the Mac is light.
uint32_t uk_look_light(void);
