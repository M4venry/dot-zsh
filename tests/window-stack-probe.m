// Live macOS smoke-test helper. Reads window metadata, or creates two disposable
// windows so tests never need to move/close the user's application windows.
#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>

extern int SLSMainConnectionID(void);
extern CGError SLSGetWindowTags(int, uint32_t, uint64_t *, int);
extern OSStatus SLSFindWindowAndOwner(int, int, int, int, CGPoint *, CGPoint *, uint32_t *, int *);

@interface TestWindow : NSWindow
@end
@implementation TestWindow
- (NSRect)constrainFrameRect:(NSRect)frame toScreen:(NSScreen *)screen { return frame; }
@end

static void output(id value) {
  NSData *data = [NSJSONSerialization dataWithJSONObject:value options:0 error:nil];
  fwrite(data.bytes, 1, data.length, stdout);
  putchar('\n');
  fflush(stdout);
}

@interface ScrollTestView : NSView
@end
@implementation ScrollTestView
- (void)scrollWheel:(NSEvent *)event {
  output(@{@"input": @"scroll", @"delta": @(event.scrollingDeltaY)});
}
@end

int main(int argc, const char **argv) {
  @autoreleasepool {
    if (argc == 3 && strcmp(argv[1], "taps") == 0) {
      uint32_t count = 0;
      CGGetEventTapList(0, NULL, &count);
      CGEventTapInformation *taps = calloc(count, sizeof(*taps));
      if (CGGetEventTapList(count, taps, &count) != kCGErrorSuccess) return 1;
      NSMutableArray *result = [NSMutableArray array];
      for (uint32_t i = 0; i < count; i++) {
        if (taps[i].tappingProcess != atoi(argv[2])) continue;
        [result addObject:@{@"mask": @(taps[i].eventsOfInterest),
          @"enabled": @(taps[i].enabled),
          @"scroll_only": @(taps[i].eventsOfInterest == CGEventMaskBit(kCGEventScrollWheel))}];
      }
      output(result);
      free(taps);
      return 0;
    }
    if (argc == 5 && strcmp(argv[1], "scroll") == 0) {
      if (!CGPreflightPostEventAccess()) {
        fprintf(stderr, "Posting test input is not permitted.\n");
        return 1;
      }
      CGEventRef event = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitLine,
                                                      1, atoi(argv[4]));
      CGEventSetLocation(event, CGPointMake(atof(argv[2]), atof(argv[3])));
      CGEventPost(kCGHIDEventTap, event);
      CFRelease(event);
      return 0;
    }
    if (argc > 1 && strcmp(argv[1], "windows") == 0) {
      [NSApplication sharedApplication];
      [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
      [NSApp finishLaunching];
      NSMutableArray *windows = [NSMutableArray array];
      CGFloat top = NSScreen.mainScreen.frame.size.height;
      for (int i = 0; i < 2; i++) {
        TestWindow *window = [[TestWindow alloc]
          initWithContentRect:NSMakeRect(500 + i * 60, top - 300 - i * 60, 500, 240)
          styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable
          backing:NSBackingStoreBuffered defer:NO];
        window.title = i == 0 ? @"Window stack test A" : @"Window stack test B";
        window.contentView = [[ScrollTestView alloc] initWithFrame:window.contentView.bounds];
        window.releasedWhenClosed = NO;
        [window makeKeyAndOrderFront:nil];
        [windows addObject:window];
      }
      [NSApp activateIgnoringOtherApps:YES];
      output(@{@"pid": @(getpid()), @"windows": @[@([windows[0] windowNumber]), @([windows[1] windowNumber])]});
      [NSApp run];
      return 0;
    }

    int cid = SLSMainConnectionID();
    NSArray *all = CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionAll, kCGNullWindowID));
    if (argc == 4 && strcmp(argv[1], "hit") == 0) {
      CGPoint point = CGPointMake(atof(argv[2]), atof(argv[3])), local = CGPointZero;
      uint32_t wid = 0;
      int owner = 0;
      OSStatus status = SLSFindWindowAndOwner(cid, 0, 1, 0, &point, &local, &wid, &owner);
      for (NSDictionary *window in all) {
        if ([window[(id)kCGWindowNumber] unsignedIntValue] == wid) {
          output(@{@"status": @(status), @"window": @(wid), @"pid": window[(id)kCGWindowOwnerPID]});
          return status != 0;
        }
      }
      output(@{@"status": @(status), @"window": @(wid)});
      return status != 0;
    }

    pid_t target = argc > 1 ? atoi(argv[1]) : getpid();
    NSMutableArray *result = [NSMutableArray array];
    for (NSDictionary *window in all) {
      if ([window[(id)kCGWindowOwnerPID] intValue] != target) continue;
      uint32_t wid = [window[(id)kCGWindowNumber] unsignedIntValue];
      uint64_t tags = 0;
      CGError status = SLSGetWindowTags(cid, wid, &tags, 64);
      [result addObject:@{@"id": @(wid), @"status": @(status), @"tags": @(tags),
        @"click_through": @((tags & (1ULL << 9)) != 0),
        @"bounds": window[(id)kCGWindowBounds]}];
    }
    output(result);
  }
}
