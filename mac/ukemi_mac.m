// What Ukemi asks macOS by itself: whether the Mac is light or dark, and to hear when that changes.
#import <AppKit/AppKit.h>
#include <fcntl.h>
#include <unistd.h>
#include "ukemi_mac.h"

static int g_pipe[2] = {-1, -1};

@interface UkLook : NSObject
@end
@implementation UkLook
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    ssize_t n = write(g_pipe[1], "!", 1);
    (void)n;
}
@end

static UkLook *g_look = nil;

int32_t uk_look_start(void) {
    if (g_look) return g_pipe[0];
    if (pipe(g_pipe) != 0) { g_pipe[0] = g_pipe[1] = -1; return -1; }
    for (int i = 0; i < 2; i++) {
        fcntl(g_pipe[i], F_SETFL, O_NONBLOCK);
        fcntl(g_pipe[i], F_SETFD, FD_CLOEXEC);
    }
    g_look = [UkLook new];
    // The app's own appearance follows the Mac, also while its window has another one.
    [NSApplication.sharedApplication addObserver:g_look forKeyPath:@"effectiveAppearance" options:0 context:NULL];
    return g_pipe[0];
}

void uk_look_drain(void) {
    char all[64];
    while (g_pipe[0] >= 0 && read(g_pipe[0], all, sizeof all) > 0) {}
}

uint32_t uk_look_light(void) {
    NSAppearanceName n = [NSApplication.sharedApplication.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return [n isEqualToString:NSAppearanceNameAqua];
}
