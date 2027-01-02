// Updates with Sparkle, in its own window. Only an app that's packed with Sparkle's framework has them, so it's loaded
// here instead of linked: a development build and the tests do without.
#include "ukemi_mac.h"
#import <AppKit/AppKit.h>

// What's used of Sparkle 2, as its headers have it.
@protocol UkUpdater <NSObject>
@property(nonatomic, readonly) BOOL canCheckForUpdates;
@property(nonatomic) BOOL automaticallyChecksForUpdates;
- (BOOL)startUpdater:(NSError **)error;
- (void)checkForUpdates;
@end
@protocol UkUpdaterController <NSObject>
- (instancetype)initWithStartingUpdater:(BOOL)start updaterDelegate:(id)updates userDriverDelegate:(id)driver;
@property(nonatomic, readonly) id<UkUpdater> updater;
@end

@interface UkUpdates : NSObject
@property(nonatomic) id<UkUpdaterController> controller;
@property(nonatomic) bool busy, waits;
/// Goes on with the restart that waits.
@property(nonatomic, copy) void (^restart)(void);
@end

@implementation UkUpdates
- (BOOL)updater:(id)updater shouldPostponeRelaunchForUpdate:(id)item untilInvokingBlock:(void (^)(void))restart {
    if (!self.busy) return NO;
    self.restart = restart;
    self.waits = true;
    uk_poke();
    return YES;
}
@end

static UkUpdates *g_updates;

uint32_t uk_updates_start(void) {
    if (g_updates) return 1;
    NSBundle *app = NSBundle.mainBundle;
    if (![app objectForInfoDictionaryKey:@"SUFeedURL"]) return 0;
    NSBundle *sparkle = [NSBundle bundleWithPath:[app.privateFrameworksPath stringByAppendingPathComponent:@"Sparkle.framework"]];
    NSError *e = nil;
    if (![sparkle loadAndReturnError:&e]) { NSLog(@"Sparkle didn't load: %@", e); return 0; }
    UkUpdates *u = [UkUpdates new];
    u.controller = [(id<UkUpdaterController>)[NSClassFromString(@"SPUStandardUpdaterController") alloc] initWithStartingUpdater:NO updaterDelegate:u userDriverDelegate:nil];
    if (![u.controller.updater startUpdater:&e]) { NSLog(@"Sparkle didn't start: %@", e); return 0; }
    g_updates = u;
    return 1;
}

void uk_updates_look(void) { [g_updates.controller.updater checkForUpdates]; }

void uk_updates_set(uint32_t looks, uint32_t busy) {
    if (!g_updates) return;
    id<UkUpdater> u = g_updates.controller.updater;
    // Setting it starts Sparkle's wait over, so only when it changed.
    if (u.automaticallyChecksForUpdates != (looks != 0)) u.automaticallyChecksForUpdates = looks != 0;
    g_updates.busy = busy != 0;
    void (^restart)(void) = g_updates.restart;
    if (busy || !restart) return;
    g_updates.restart = nil;
    restart();
}

uint32_t uk_updates_wait(void) {
    bool waits = g_updates.waits;
    g_updates.waits = false;
    return waits;
}
