/**
 * Modified MIT License
 *
 * Copyright 2023 OneSignal
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * 1. The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * 2. All copies of substantial portions of the Software may only be used in
 * connection with services provided by OneSignal.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

#import "./include/onesignal_flutter/OSFlutterNotifications.h"
#import "./include/onesignal_flutter/OSFlutterCategories.h"
#import <OneSignalFramework/OneSignalFramework.h>
#import <OneSignalNotifications/OneSignalNotifications.h>

@implementation OSFlutterNotifications

+ (instancetype)sharedInstance {
  static OSFlutterNotifications *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [OSFlutterNotifications new];
    sharedInstance.onWillDisplayEventCache = [NSMutableDictionary new];
    sharedInstance.preventedDefaultCache = [NSMutableDictionary new];
    sharedInstance.willDisplayDispatchingIds = [NSMutableSet new];
  });
  return sharedInstance;
}

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {

  OSFlutterNotifications.sharedInstance.channel =
      [FlutterMethodChannel methodChannelWithName:@"OneSignal#notifications"
                                  binaryMessenger:[registrar messenger]];

  [registrar
      addMethodCallDelegate:OSFlutterNotifications.sharedInstance
                    channel:OSFlutterNotifications.sharedInstance.channel];
}

- (void)handleMethodCall:(FlutterMethodCall *)call
                  result:(FlutterResult)result {
  if ([@"OneSignal#permission" isEqualToString:call.method])
    result(@([OneSignal.Notifications permission]));
  else if ([@"OneSignal#permissionNative" isEqualToString:call.method])
    [self permissionNative:call withResult:result];
  else if ([@"OneSignal#canRequestPermission" isEqualToString:call.method])
    result(@([OneSignal.Notifications canRequestPermission]));
  else if ([@"OneSignal#clearAll" isEqualToString:call.method])
    [self clearAll:call withResult:result];
  else if ([@"OneSignal#requestPermission" isEqualToString:call.method])
    [self requestPermission:call withResult:result];
  else if ([@"OneSignal#registerForProvisionalAuthorization"
               isEqualToString:call.method])
    [self registerForProvisionalAuthorization:call withResult:result];
  else if ([@"OneSignal#displayNotification" isEqualToString:call.method])
    [self displayNotification:call withResult:result];
  else if ([@"OneSignal#preventDefault" isEqualToString:call.method])
    [self preventDefault:call withResult:result];
  else if ([@"OneSignal#lifecycleInit" isEqualToString:call.method])
    [self lifecycleInit:call withResult:result];
  else if ([@"OneSignal#proceedWithWillDisplay" isEqualToString:call.method])
    [self proceedWithWillDisplay:call withResult:result];
  else if ([@"OneSignal#addNativeClickListener" isEqualToString:call.method])
    [self registerClickListener:call withResult:result];
  else
    result(FlutterMethodNotImplemented);
}

- (void)permissionNative:(FlutterMethodCall *)call
              withResult:(FlutterResult)result {
  OSNotificationPermission permission =
      [OneSignal.Notifications permissionNative];
  result(@((int)permission));
}

- (void)clearAll:(FlutterMethodCall *)call withResult:(FlutterResult)result {
  [OneSignal.Notifications clearAll];
  result(nil);
}

- (void)requestPermission:(FlutterMethodCall *)call
               withResult:(FlutterResult)result {
  BOOL fallbackToSettings = [call.arguments[@"fallbackToSettings"] boolValue];

  [OneSignal.Notifications
       requestPermission:^(BOOL accepted) {
         result(@(accepted));
       }
      fallbackToSettings:fallbackToSettings];
}

- (void)registerForProvisionalAuthorization:(FlutterMethodCall *)call
                                 withResult:(FlutterResult)result {
  [OneSignal.Notifications
      registerForProvisionalAuthorization:^(BOOL accepted) {
        result(@(accepted));
      }];
}

- (void)lifecycleInit:(FlutterMethodCall *)call
           withResult:(FlutterResult)result {
  [OneSignal.Notifications removeForegroundLifecycleListener:self];
  [OneSignal.Notifications addForegroundLifecycleListener:self];
  [OneSignal.Notifications removePermissionObserver:self];
  [OneSignal.Notifications addPermissionObserver:self];
  [self.onWillDisplayEventCache removeAllObjects];
  [self.preventedDefaultCache removeAllObjects];
  [self.willDisplayDispatchingIds removeAllObjects];
  result(nil);
}

- (void)registerClickListener:(FlutterMethodCall *)call
                   withResult:(FlutterResult)result {
  [OneSignal.Notifications removeClickListener:self];
  [OneSignal.Notifications addClickListener:self];
  result(nil);
}

- (void)onNotificationPermissionDidChange:(BOOL)permission {
  [self.channel invokeMethod:@"OneSignal#onNotificationPermissionDidChange"
                   arguments:@{@"permission" : @(permission)}];
}

#pragma mark Received in Notification Lifecycle Event

- (void)onWillDisplayNotification:(OSNotificationWillDisplayEvent *)event {
  NSString *notificationId = event.notification.notificationId;
  // An id still mid-dispatch means this is a re-entrant willDisplay caused by
  // another UNUserNotificationCenterDelegate (e.g. firebase_messaging)
  // forwarding the original willPresent back into OneSignal's swizzled handler.
  // Tracked separately from the event cache so the cache can outlive the
  // dispatch (a prevented notification may be displayed later) without a stale
  // entry suppressing a genuinely new notification that reuses the id.
  BOOL isReentrantDuplicate =
      [self.willDisplayDispatchingIds containsObject:notificationId];
  /// Our bridge layer needs to preventDefault so that the Flutter listener has
  /// time to preventDefault before the notification is displayed
  [event preventDefault];
  // Only forward the first dispatch to Flutter so the listener fires once.
  if (isReentrantDuplicate) {
    return;
  }
  [self.willDisplayDispatchingIds addObject:notificationId];
  self.onWillDisplayEventCache[notificationId] = event;
  [self.channel invokeMethod:@"OneSignal#onWillDisplayNotification"
                   arguments:event.toJson];
  // The re-entrant willPresent forwarding (e.g. firebase_messaging) happens
  // synchronously within this same runloop iteration, so deferring removal to
  // the next iteration keeps the guard live for exactly that window. Pinning it
  // to the dispatch end (rather than proceedWithWillDisplay:, which depends on
  // a Dart round-trip that can be slow or never complete if a listener throws)
  // avoids both misclassifying a genuinely new same-id push and leaking the id
  // permanently.
  __weak typeof(self) weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf.willDisplayDispatchingIds removeObject:notificationId];
  });
}

/// Our bridge layer needs to preventDefault so that the Flutter listener has
/// time to preventDefault before the notification is displayed This function is
/// called after all of the flutter listeners have responded to the willDisplay
/// event. If any of them have called preventDefault we will not call display().
/// Otherwise we will display.
- (void)proceedWithWillDisplay:(FlutterMethodCall *)call
                    withResult:(FlutterResult)result {
  NSString *notificationId = call.arguments[@"notificationId"];
  // Defensive: the id is normally cleared on the runloop iteration after the
  // willDisplay dispatch (see onWillDisplayNotification:). This catches any
  // case where that hasn't happened yet.
  [self.willDisplayDispatchingIds removeObject:notificationId];
  OSNotificationWillDisplayEvent *event =
      self.onWillDisplayEventCache[notificationId];
  if (!event) {
    // Already consumed for this id, typically because a listener called
    // notification.display() (which displays and evicts) before this automatic
    // proceed ran. Nothing left to do.
    result(nil);
    return;
  }
  if (self.preventedDefaultCache[notificationId]) {
    // Keep the cached event so the app can still call display() later.
    result(nil);
    return;
  }
  [event.notification display];
  // Displayed: evict so the cache doesn't grow without bound.
  [self.onWillDisplayEventCache removeObjectForKey:notificationId];
  result(nil);
}

- (void)preventDefault:(FlutterMethodCall *)call
            withResult:(FlutterResult)result {
  NSString *notificationId = call.arguments[@"notificationId"];
  OSNotificationWillDisplayEvent *event =
      self.onWillDisplayEventCache[notificationId];

  if (!event) {
    [OneSignalLog
        onesignalLog:ONE_S_LL_ERROR
             message:[NSString
                         stringWithFormat:
                             @"OneSignal (objc): could not find notification "
                             @"will display event for notification with id: %@",
                             notificationId]];
    return;
  }
  [event preventDefault];
  self.preventedDefaultCache[event.notification.notificationId] = event;
  result(nil);
}

- (void)displayNotification:(FlutterMethodCall *)call
                 withResult:(FlutterResult)result {
  NSString *notificationId = call.arguments[@"notificationId"];
  OSNotificationWillDisplayEvent *event =
      self.onWillDisplayEventCache[notificationId];

  if (!event) {
    // Already consumed for this id, typically because a sibling willDisplay
    // listener already called display() (which displays and evicts). The
    // OneSignal-iOS display is idempotent, so this is a benign no-op rather
    // than an error.
    result(nil);
    return;
  }
  [event.notification display];
  // Manual display ends this notification's lifecycle; drop both cache entries.
  [self.onWillDisplayEventCache removeObjectForKey:notificationId];
  [self.preventedDefaultCache removeObjectForKey:notificationId];
  result(nil);
}

#pragma mark Notification Click

- (void)onClickNotification:(OSNotificationClickEvent *_Nonnull)event {
  [self.channel invokeMethod:@"OneSignal#onClickNotification"
                   arguments:event.toJson];
}

@end
