#import "PokkeNative.h"
#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>

static NSArray *Children(AXUIElementRef element) {
    CFTypeRef value = NULL;
    AXUIElementCopyAttributeValue(element,kAXChildrenAttribute,&value);
    id result = CFBridgingRelease(value);
    return [result isKindOfClass:NSArray.class] ? result : @[];
}

// MenuBarAgent exposes a proxy for each owner under a per-display window.
// Do not request titles or read other app windows.
static NSArray *Entries(pid_t target) {
    NSRunningApplication *agent = [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.MenuBarAgent"].firstObject;
    if (!agent || !AXIsProcessTrusted()) return @[];
    AXUIElementRef root = AXUIElementCreateApplication(agent.processIdentifier);
    AXUIElementSetMessagingTimeout(root,0.25);
    NSMutableArray *results = [NSMutableArray array];
    for (id window in Children(root)) {
        for (id proxy in Children((__bridge AXUIElementRef)window)) {
            for (id child in Children((__bridge AXUIElementRef)proxy)) {
                pid_t pid = 0;
                AXUIElementGetPid((__bridge AXUIElementRef)child,&pid);
                if (pid <= 0 || pid == agent.processIdentifier) continue;
                if (!target) [results addObject:@(pid)];
                else if (pid == target) [results addObject:child];
            }
        }
    }
    CFRelease(root);
    return results;
}
NSArray *MPItemPIDs(void) { return Entries(0); }
BOOL MPOpen(pid_t pid, BOOL secondary) {
    if (pid <= 0) return NO;
    for (id node in Entries(pid)) {
        AXUIElementRef item = (__bridge AXUIElementRef)node;
        AXUIElementSetMessagingTimeout(item,0.45);
        CFTypeRef role = NULL;
        AXUIElementCopyAttributeValue(item,kAXRoleAttribute,&role);
        NSString *kind = CFBridgingRelease(role);
        if (![kind isEqual:@"AXButton"] && ![kind isEqual:@"AXMenuBarItem"]) continue;
        AXError result = AXUIElementPerformAction(item,secondary ? kAXShowMenuAction : kAXPressAction);
        // A synchronous menu may block until the user dismisses it. Never retry a press.
        return result == kAXErrorSuccess;
    }
    return NO;
}

static EventHotKeyRef key;
static EventHandlerRef handler;
static void (^toggle)(void);
static OSStatus Trigger(EventHandlerCallRef next, EventRef event, void *context) {
    EventHotKeyID pressed;
    if (GetEventParameter(event,kEventParamDirectObject,typeEventHotKeyID,NULL,sizeof(pressed),NULL,&pressed)
        || pressed.signature != 'MPOK' || pressed.id != 1 || !toggle) return eventNotHandledErr;
    dispatch_async(dispatch_get_main_queue(),toggle);
    return noErr;
}
void MPStopShortcut(void) {
    if (key) UnregisterEventHotKey(key);
    if (handler) RemoveEventHandler(handler);
    key = NULL;
    handler = NULL;
    toggle = nil;
}
BOOL MPShortcut(void (^action)(void)) {
    MPStopShortcut();
    EventTypeSpec type = {kEventClassKeyboard,kEventHotKeyPressed};
    if (InstallApplicationEventHandler(Trigger,1,&type,NULL,&handler) ||
        RegisterEventHotKey(kVK_ANSI_P,controlKey|optionKey,(EventHotKeyID){'MPOK',1},GetApplicationEventTarget(),0,&key)) {
        MPStopShortcut();
        return NO;
    }
    toggle = [action copy];
    return YES;
}

// Read only geometry owned by MenuBarAgent. A native item always takes priority.
double MPAnchor(void) {
    NSRunningApplication *agent = [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.MenuBarAgent"].firstObject;
    if (!agent || !AXIsProcessTrusted()) return 0;
    AXUIElementRef root = AXUIElementCreateApplication(agent.processIdentifier);
    AXUIElementSetMessagingTimeout(root,0.15);
    CGFloat left = NSScreen.screens.firstObject.frame.size.width;
    BOOL native = NO, found = NO;
    for (id window in Children(root)) {
        for (id proxy in Children((__bridge AXUIElementRef)window)) {
            CFTypeRef value = NULL;
            CGPoint point;
            AXUIElementCopyAttributeValue((__bridge AXUIElementRef)proxy,kAXPositionAttribute,&value);
            if (!value) continue;
            BOOL valid = CFGetTypeID(value)==AXValueGetTypeID() && AXValueGetValue(value,kAXValueCGPointType,&point);
            CFRelease(value);
            if (!valid || point.y != 0 || point.x <= 0) continue;
            for (id child in Children((__bridge AXUIElementRef)proxy)) {
                pid_t owner = 0;
                AXUIElementGetPid((__bridge AXUIElementRef)child,&owner);
                if (owner == NSProcessInfo.processInfo.processIdentifier) native = YES;
                if (point.x < left) { left = point.x; found = YES; }
            }
        }
    }
    CFRelease(root);
    if (!found) return 0;
    return native ? -left : left;
}
