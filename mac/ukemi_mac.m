// What Ukemi asks macOS by itself: whether the Mac is light or dark, to hear when that changes, and the menu bar.
#import <AppKit/AppKit.h>
#include <CoreServices/CoreServices.h>
#include <fcntl.h>
#include <limits.h>
#include <objc/runtime.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "ukemi_mac.h"

static int g_pipe[2] = {-1, -1};

static int32_t g_chosen = -1;
static NSString *g_menus = nil;
static bool g_open = false;
static void fill_menus(void);

static void tell(void) {
    if (g_pipe[1] >= 0) { ssize_t n = write(g_pipe[1], "!", 1); (void)n; }
}

@interface UkLook : NSObject
@end
@implementation UkLook
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context { tell(); }

- (void)gotWindow:(NSNotification *)note { fill_menus(); }

- (void)choose:(NSMenuItem *)item {
    // One that was replaced meanwhile isn't in the menu bar anymore, and its number is another one's by now.
    NSMenu *menu = item.menu;
    while (menu.supermenu) menu = menu.supermenu;
    if (!menu || menu != NSApplication.sharedApplication.mainMenu) return;
    g_chosen = (int32_t)item.tag;
    tell();
}

- (void)pick:(NSMenuItem *)item {
    g_chosen = (int32_t)item.tag;
    tell();
}

- (void)menuOpened:(NSNotification *)note { if (note.object == NSApplication.sharedApplication.mainMenu) g_open = true; }

// What was chosen is known only after this, so the menus are filled again a little later.
- (void)menuClosed:(NSNotification *)note {
    if (note.object != NSApplication.sharedApplication.mainMenu) return;
    dispatch_async(dispatch_get_main_queue(), ^{ g_open = false; tell(); });
}

- (void)showAbout:(id)sender {
    NSString *version = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSDictionary *small = @{ NSFontAttributeName: [NSFont systemFontOfSize:NSFont.smallSystemFontSize], NSForegroundColorAttributeName: NSColor.secondaryLabelColor };
    [NSApplication.sharedApplication orderFrontStandardAboutPanelWithOptions:@{
        NSAboutPanelOptionApplicationName: @"Ukemi",
        NSAboutPanelOptionApplicationVersion: version ?: @"in development",
        // The build number would be the same one again.
        NSAboutPanelOptionVersion: @"",
        NSAboutPanelOptionCredits: [[NSAttributedString alloc] initWithString:@"See what a change to your Jujutsu repository does before you make it." attributes:small],
    }];
}
@end

static UkLook *g_look = nil;

// Only shows its keys. The window handles them, since what's open there decides what they do.
@interface UkMenu : NSMenu
@end
@implementation UkMenu
- (BOOL)performKeyEquivalent:(NSEvent *)event { return NO; }
@end

// The menus that Blood makes keep the keys of its own items. Those added to them only show theirs.
@interface UkSharedMenu : NSMenu
@end
@implementation UkSharedMenu
- (BOOL)performKeyEquivalent:(NSEvent *)event {
    NSMutableArray<NSMenuItem *> *mine = [NSMutableArray new];
    NSMutableArray<NSString *> *keys = [NSMutableArray new];
    for (NSMenuItem *item in self.itemArray) {
        if (item.target != g_look || item.keyEquivalent.length == 0) continue;
        [mine addObject:item];
        [keys addObject:item.keyEquivalent];
        item.keyEquivalent = @"";
    }
    BOOL done = [super performKeyEquivalent:event];
    for (NSUInteger i = 0; i < mine.count; i++) mine[i].keyEquivalent = keys[i];
    return done;
}
@end

// Marks the lines and the menus inside of others that are added here.
static NSString *const MINE = @"ukemi";

static NSMenuItem *new_item(NSString *title, SEL does, NSInteger tag) {
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:does keyEquivalent:@""];
    item.target = g_look;
    item.tag = tag;
    item.representedObject = MINE;
    return item;
}

static NSMenuItem *new_line(void) {
    NSMenuItem *line = NSMenuItem.separatorItem;
    line.representedObject = MINE;
    return line;
}

static void show_key(NSMenuItem *item, NSString *code, NSString *bits) {
    unichar key = (unichar)code.intValue;
    int mods = bits.intValue;
    item.keyEquivalent = key ? [NSString stringWithCharacters:&key length:1] : @"";
    item.keyEquivalentModifierMask = (mods & 1 ? NSEventModifierFlagCommand : 0) | (mods & 2 ? NSEventModifierFlagShift : 0) | (mods & 4 ? NSEventModifierFlagOption : 0) | (mods & 8 ? NSEventModifierFlagControl : 0);
}

// Blood makes the menu bar with its window. Its first menu only has Hide and Quit, so these go above them.
static NSMenuItem *g_settings = nil, *g_updates = nil;
static void app_items(NSMenu *menu) {
    if (g_settings) return;
    g_settings = new_item(@"Settings…", @selector(choose:), 9999);
    g_updates = new_item(@"Check for Updates…", @selector(choose:), 9998);
    NSArray<NSMenuItem *> *first = @[new_item(@"About Ukemi", @selector(showAbout:), 0), g_updates, new_line(), g_settings, new_line()];
    for (NSUInteger i = 0; i < first.count; i++) [menu insertItem:first[i] atIndex:(NSInteger)i];
    menu.title = @"Ukemi";
    // Blood made it, and this class adds nothing but a method.
    object_setClass(menu, UkSharedMenu.class);
    for (NSMenuItem *item in menu.itemArray) {
        if (item.action == @selector(hide:)) item.title = @"Hide Ukemi";
        if ([item.keyEquivalent isEqualToString:@"q"]) item.title = @"Quit Ukemi";
    }
}

static NSMenu *menu_named(NSMenu *bar, NSString *title) {
    for (NSMenuItem *top in bar.itemArray) if ([top.submenu.title isEqualToString:title]) return top.submenu;
    NSMenu *menu = [[UkMenu alloc] initWithTitle:title];
    menu.autoenablesItems = NO;
    NSMenuItem *top = [[NSMenuItem alloc] initWithTitle:title action:nil keyEquivalent:@""];
    top.submenu = menu;
    bool help = [title isEqualToString:@"Help"];
    NSInteger window = [bar indexOfItemWithSubmenu:NSApplication.sharedApplication.windowsMenu];
    [bar insertItem:top atIndex:[title isEqualToString:@"File"] ? 1 : help || window < 0 ? bar.numberOfItems : window];
    if (help) NSApplication.sharedApplication.helpMenu = menu;
    return menu;
}

// Takes the items of the last time out, and puts these in. `State.write_bar` says what the lines are.
static void fill_menus(void) {
    NSMenu *bar = NSApplication.sharedApplication.mainMenu;
    if (!bar || !g_menus) return;
    app_items(bar.itemArray.firstObject.submenu);
    NSMenu *menu = nil;
    __block NSMenu *inner = nil;
    // Where the next item goes: at the end, but in View above what Blood has there.
    __block NSInteger at = 0;
    void (^add)(NSMenu *, NSMenuItem *) = ^(NSMenu *to, NSMenuItem *item) { if (to == inner) [to addItem:item]; else [to insertItem:item atIndex:at++]; };
    for (NSString *line in [g_menus componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *f = [line componentsSeparatedByString:@"\t"];
        NSString *kind = f[0];
        if ([kind isEqualToString:@"K"] && f.count == 3) show_key(g_settings, f[1], f[2]);
        else if ([kind isEqualToString:@"U"] && f.count == 3) show_key(g_updates, f[1], f[2]);
        else if ([kind isEqualToString:@"M"] && f.count == 2) {
            menu = menu_named(bar, f[1]);
            inner = nil;
            for (NSMenuItem *item in menu.itemArray) if (item.representedObject == MINE) [menu removeItem:item];
            bool view = [f[1] isEqualToString:@"View"], edit = [f[1] isEqualToString:@"Edit"];
            if (view || edit) object_setClass(menu, UkSharedMenu.class);
            at = 0;
            if (view) [menu insertItem:new_line() atIndex:0];
            if (edit) {
                NSInteger all = [menu indexOfItemWithTarget:nil andAction:@selector(selectAll:)];
                at = all < 0 ? menu.numberOfItems : all + 1;
                add(menu, new_line());
            }
        } else if (!menu) continue;
        else if ([kind isEqualToString:@"S"] && f.count == 2) {
            NSMenuItem *top = new_item(f[1], nil, 0);
            top.target = nil;
            NSMenu *sub = [[UkMenu alloc] initWithTitle:f[1]];
            sub.autoenablesItems = NO;
            top.submenu = sub;
            add(menu, top);
            inner = sub;
        } else if ([kind isEqualToString:@"E"]) inner = nil;
        else if ([kind isEqualToString:@"L"]) add(inner ?: menu, new_line());
        else if ([kind isEqualToString:@"I"] && f.count == 6) {
            bool can = ![f[1] isEqualToString:@"-"];
            // Blood's menus ask whether there's something that does it. Without an action there isn't.
            NSMenuItem *item = new_item(f[5], can ? @selector(choose:) : nil, can ? f[1].intValue : -1);
            show_key(item, f[2], f[3]);
            item.state = f[4].intValue ? NSControlStateValueOn : NSControlStateValueOff;
            item.enabled = can;
            add(inner ?: menu, item);
        }
    }
}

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
    [NSNotificationCenter.defaultCenter addObserver:g_look selector:@selector(gotWindow:) name:NSWindowDidBecomeMainNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:g_look selector:@selector(menuOpened:) name:NSMenuDidBeginTrackingNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:g_look selector:@selector(menuClosed:) name:NSMenuDidEndTrackingNotification object:nil];
    return g_pipe[0];
}

void uk_look_drain(void) {
    char all[64];
    while (g_pipe[0] >= 0 && read(g_pipe[0], all, sizeof all) > 0) {}
}

void uk_poke(void) { tell(); }

uint32_t uk_look_light(void) {
    NSAppearanceName n = [NSApplication.sharedApplication.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return [n isEqualToString:NSAppearanceNameAqua];
}

void uk_menus(const uint8_t *text, size_t n) {
    g_menus = [[NSString alloc] initWithBytes:text length:n encoding:NSUTF8StringEncoding];
    fill_menus();
}

void uk_pop(const uint8_t *text, size_t n, uint32_t light) {
    NSString *all = [[NSString alloc] initWithBytes:text length:n encoding:NSUTF8StringEncoding];
    NSMenu *menu = [[UkMenu alloc] initWithTitle:@""];
    menu.autoenablesItems = NO;
    // The window can have other colors than the Mac.
    menu.appearance = [NSAppearance appearanceNamed:light ? NSAppearanceNameAqua : NSAppearanceNameDarkAqua];
    for (NSString *line in [all componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *f = [line componentsSeparatedByString:@"\t"];
        if ([f[0] isEqualToString:@"L"]) [menu addItem:new_line()];
        if (![f[0] isEqualToString:@"I"] || f.count != 6) continue;
        bool can = ![f[1] isEqualToString:@"-"];
        NSMenuItem *item = new_item(f[5], can ? @selector(pick:) : nil, can ? f[1].intValue : -1);
        show_key(item, f[2], f[3]);
        item.state = f[4].intValue ? NSControlStateValueOn : NSControlStateValueOff;
        item.enabled = can;
        [menu addItem:item];
    }
    // It holds this thread until it closes, so what's being drawn is finished first.
    NSEvent *click = NSApplication.sharedApplication.currentEvent;
    bool there = click.type == NSEventTypeRightMouseDown && click.window;
    NSPoint at = there ? [click.window convertPointToScreen:click.locationInWindow] : NSEvent.mouseLocation;
    dispatch_async(dispatch_get_main_queue(), ^{ [menu popUpMenuPositioningItem:nil atLocation:at inView:nil]; });
}

uint32_t uk_menu_open(void) { return g_open; }

int32_t uk_chosen(void) {
    int32_t n = g_chosen;
    g_chosen = -1;
    return n;
}

// Any app could say that it opens such links, so its ID has to be right too.
static NSURL *oxblood(void) {
    NSURL *app = [NSWorkspace.sharedWorkspace URLForApplicationToOpenURL:[NSURL URLWithString:@"oxblood://"]];
    return app && [[NSBundle bundleWithURL:app].bundleIdentifier isEqualToString:@"com.develiott.Oxblood"] ? app : nil;
}

uint32_t uk_has_oxblood(void) { return oxblood() != nil; }

uint32_t uk_open_oxblood(const uint8_t *link, size_t link_n, const uint8_t *url, size_t url_n) {
    NSURL *app = oxblood();
    NSString *l = [[NSString alloc] initWithBytes:link length:link_n encoding:NSUTF8StringEncoding];
    NSString *u = [[NSString alloc] initWithBytes:url length:url_n encoding:NSUTF8StringEncoding];
    NSURL *to = l ? [NSURL URLWithString:l] : nil;
    NSURL *web = u ? [NSURL URLWithString:u] : nil;
    if (!app || !to || !web) return 0;
    [NSWorkspace.sharedWorkspace openURLs:@[to] withApplicationAtURL:app configuration:[NSWorkspaceOpenConfiguration configuration]
        completionHandler:^(NSRunningApplication *ran, NSError *error) {
            (void)ran;
            if (error) dispatch_async(dispatch_get_main_queue(), ^{ [NSWorkspace.sharedWorkspace openURL:web]; });
        }];
    return 1;
}

// Where the window is. Full screen isn't kept, but what it goes back to is.
static NSString *g_place_file = nil;
static NSString *g_place = nil;
static __weak NSWindow *g_window = nil;
static bool g_full = false;

void uk_window_save(void) {
    NSWindow *win = g_window;
    if (!g_place_file || !win || g_full || (win.styleMask & NSWindowStyleMaskFullScreen)) return;
    NSString *now = win.stringWithSavedFrame;
    if ([now isEqualToString:g_place]) return;
    [NSFileManager.defaultManager createDirectoryAtPath:g_place_file.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    if ([now writeToFile:g_place_file atomically:YES encoding:NSUTF8StringEncoding error:nil]) g_place = now;
}

@interface UkPlace : NSObject
@end
@implementation UkPlace
// Blood centers the window before it shows it, and that's the first that's heard of it.
- (void)moved:(NSNotification *)note {
    NSWindow *win = note.object;
    if (!g_window) {
        if ([win isKindOfClass:NSPanel.class] || !(win.styleMask & NSWindowStyleMaskResizable) || !win.delegate) return;
        g_window = win;
        // Moves it onto a screen if the one it was on is gone.
        if (g_place) [win setFrameFromString:g_place];
        return;
    }
    if (win == g_window) [self later];
}
- (void)sized:(NSNotification *)note { if (g_window && note.object == g_window) [self later]; }
- (void)later {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(save) object:nil];
    [self performSelector:@selector(save) withObject:nil afterDelay:0.4 inModes:@[NSRunLoopCommonModes]];
}
- (void)save { uk_window_save(); }
- (void)willFill:(NSNotification *)note { if (note.object == g_window) { uk_window_save(); g_full = true; } }
- (void)leftFull:(NSNotification *)note { if (note.object == g_window) { g_full = false; [self later]; } }
- (void)quits:(NSNotification *)note { uk_window_save(); }
- (void)closes:(NSNotification *)note { if (note.object == g_window) uk_window_save(); }
@end

static UkPlace *g_keeper = nil;

uint64_t uk_window_keep(const uint8_t *path, size_t n) {
    if (g_keeper) return 0;
    g_place_file = [[NSString alloc] initWithBytes:path length:n encoding:NSUTF8StringEncoding];
    if (!g_place_file) return 0;
    g_keeper = [UkPlace new];
    NSNotificationCenter *all = NSNotificationCenter.defaultCenter;
    [all addObserver:g_keeper selector:@selector(moved:) name:NSWindowDidMoveNotification object:nil];
    [all addObserver:g_keeper selector:@selector(sized:) name:NSWindowDidResizeNotification object:nil];
    [all addObserver:g_keeper selector:@selector(willFill:) name:NSWindowWillEnterFullScreenNotification object:nil];
    [all addObserver:g_keeper selector:@selector(leftFull:) name:NSWindowDidExitFullScreenNotification object:nil];
    [all addObserver:g_keeper selector:@selector(closes:) name:NSWindowWillCloseNotification object:nil];
    // An update quits the app without closing the window first.
    [all addObserver:g_keeper selector:@selector(quits:) name:NSApplicationWillTerminateNotification object:nil];
    // Its position, its size, and those of its screen.
    NSString *was = [NSString stringWithContentsOfFile:g_place_file encoding:NSUTF8StringEncoding error:nil];
    NSArray<NSString *> *f = [was componentsSeparatedByString:@" "];
    if (f.count < 8) return 0;
    double w = f[2].doubleValue, h = f[3].doubleValue;
    if (!(w >= 200 && w <= 20000 && h >= 200 && h <= 20000)) return 0;
    g_place = was;
    return (uint64_t)w << 32 | (uint64_t)h;
}

// What changes in the repository that's open. FSEvents only says in which folder.
static FSEventStreamRef g_stream = NULL;
static dispatch_queue_t g_watch_queue = nil;
static NSLock *g_watch_lock = nil;
static NSMutableOrderedSet<NSString *> *g_touched = nil;
static NSString *g_watch_root = nil, *g_watch_heads = nil;

// The path without links in it, which is how FSEvents writes them.
static NSString *real_path(NSString *path) {
    char all[PATH_MAX];
    return realpath(path.fileSystemRepresentation, all) ? [NSFileManager.defaultManager stringWithFileSystemRepresentation:all length:strlen(all)] : path;
}

static bool is_in(NSString *path, NSString *folder) { return [path isEqualToString:folder] || [path hasPrefix:[folder stringByAppendingString:@"/"]]; }

// What to say of a folder that changed, or nil if it's about nothing that shows.
static NSString *touched(NSString *path) {
    while (path.length > 1 && [path hasSuffix:@"/"]) path = [path substringToIndex:path.length - 1];
    if (is_in(path, g_watch_heads)) return @"@";
    if ([path isEqualToString:g_watch_root]) return @".";
    if (!is_in(path, g_watch_root)) return nil;
    NSString *in = [path substringFromIndex:g_watch_root.length + 1];
    // A commit or a fetch with Git. `jj` keeps refs of its own next to these.
    for (NSString *refs in @[@".git/refs/heads", @".git/refs/remotes", @".git/refs/tags", @".git/logs"]) if (is_in(in, refs)) return @"@";
    for (NSString *part in in.pathComponents) if ([part isEqualToString:@".git"] || [part isEqualToString:@".jj"]) return nil;
    return [in containsString:@"\n"] ? @"." : in;
}

static void heard(ConstFSEventStreamRef stream, void *info, size_t n, void *paths, const FSEventStreamEventFlags flags[], const FSEventStreamEventId ids[]) {
    (void)stream; (void)info; (void)flags; (void)ids;
    NSArray<NSString *> *all = (__bridge NSArray *)paths;
    bool some = false;
    [g_watch_lock lock];
    for (size_t i = 0; i < n; i++) {
        NSString *what = touched(all[i]);
        if (!what) continue;
        some = true;
        // With this many, which ones doesn't matter.
        if (g_touched.count < 500) [g_touched addObject:what];
    }
    [g_watch_lock unlock];
    if (some) tell();
}

void uk_watch(const uint8_t *path, size_t n) {
    if (!g_watch_lock) {
        g_watch_lock = [NSLock new];
        g_touched = [NSMutableOrderedSet new];
        g_watch_queue = dispatch_queue_create("com.develiott.Ukemi.watch", DISPATCH_QUEUE_SERIAL);
        [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidChangeOcclusionStateNotification object:nil queue:nil usingBlock:^(NSNotification *note) { if (note.object == g_window) tell(); }];
    }
    if (g_stream) {
        FSEventStreamStop(g_stream);
        FSEventStreamInvalidate(g_stream);
        FSEventStreamRelease(g_stream);
        g_stream = NULL;
        // One that's being told of something right now is done after this.
        dispatch_sync(g_watch_queue, ^{});
    }
    [g_watch_lock lock];
    [g_touched removeAllObjects];
    [g_watch_lock unlock];
    NSString *root = [[NSString alloc] initWithBytes:path length:n encoding:NSUTF8StringEncoding];
    if (!root.length) return;
    g_watch_root = real_path(root);
    // In a workspace that was added to a repository, this is a file that says where that is.
    NSString *inside = [g_watch_root stringByAppendingPathComponent:@".jj"];
    NSString *repo = [inside stringByAppendingPathComponent:@"repo"];
    BOOL folder = NO;
    if ([NSFileManager.defaultManager fileExistsAtPath:repo isDirectory:&folder] && !folder) {
        NSString *to = [NSString stringWithContentsOfFile:repo encoding:NSUTF8StringEncoding error:nil];
        if (to.length) repo = to.isAbsolutePath ? to : [inside stringByAppendingPathComponent:to];
    }
    g_watch_heads = [real_path(repo) stringByAppendingPathComponent:@"op_heads"];
    NSMutableArray<NSString *> *all = [NSMutableArray arrayWithObject:g_watch_root];
    if (!is_in(g_watch_heads, g_watch_root)) [all addObject:g_watch_heads];
    g_stream = FSEventStreamCreate(NULL, heard, NULL, (__bridge CFArrayRef)all, kFSEventStreamEventIdSinceNow, 0.25, kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagNoDefer);
    if (!g_stream) return;
    FSEventStreamSetDispatchQueue(g_stream, g_watch_queue);
    FSEventStreamStart(g_stream);
}

uint64_t uk_watched(uint8_t *out, size_t room) {
    if (!g_watch_lock) return 0;
    [g_watch_lock lock];
    NSData *all = [[g_touched.array componentsJoinedByString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    [g_touched removeAllObjects];
    [g_watch_lock unlock];
    if (all.length > room) { if (room == 0) return 0; out[0] = '.'; return 1; }
    memcpy(out, all.bytes, all.length);
    return all.length;
}

uint32_t uk_in_sight(void) {
    NSWindow *win = g_window;
    return !win || (win.occlusionState & NSWindowOcclusionStateVisible) != 0;
}

uint32_t uk_held(void) {
    NSEventModifierFlags all = NSEvent.modifierFlags;
    return all & NSEventModifierFlagShift ? 2 : all & NSEventModifierFlagCommand ? 1 : 0;
}
