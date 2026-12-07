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

#import "./include/onesignal_flutter/OSFlutterInAppMessages.h"
#import "./include/onesignal_flutter/OSFlutterCategories.h"
#import <OneSignalFramework/OneSignalFramework.h>

// OneSignalFramework looks up this class name to find the module. Without it,
// every OneSignal.InAppMessages access logs a "not found" warning.
static BOOL inAppMessagesAvailable(void) {
  return NSClassFromString(@"OneSignalInAppMessages") != nil;
}

// Plain functions instead of categories: a category on an in-app message class
// links that class, which breaks builds that exclude OneSignalInAppMessages.
static NSDictionary *messageJson(OSInAppMessage *message) {
  NSMutableDictionary *json = [NSMutableDictionary new];
  json[@"message_id"] = message.messageId;
  return json;
}

static NSDictionary *messageEventJson(OSInAppMessage *message) {
  return @{@"message" : messageJson(message)};
}

static NSString *urlTargetString(OSInAppMessageActionUrlType urlTarget) {
  switch (urlTarget) {
  case OSInAppMessageActionUrlTypeSafari:
    return @"browser";
  case OSInAppMessageActionUrlTypeWebview:
    return @"webview";
  case OSInAppMessageActionUrlTypeReplaceContent:
    return @"replacement";
  }
  return nil;
}

static NSDictionary *clickEventJson(OSInAppMessageClickEvent *event) {
  NSMutableDictionary *result = [NSMutableDictionary new];
  result[@"action_id"] = event.result.actionId;
  result[@"url"] = event.result.url;
  result[@"url_target"] = urlTargetString(event.result.urlTarget);
  result[@"closing_message"] = @(event.result.closingMessage);
  return @{@"message" : messageJson(event.message), @"result" : result};
}

@implementation OSFlutterInAppMessages

+ (instancetype)sharedInstance {
  static OSFlutterInAppMessages *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [OSFlutterInAppMessages new];
  });
  return sharedInstance;
}

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {

  OSFlutterInAppMessages.sharedInstance.channel =
      [FlutterMethodChannel methodChannelWithName:@"OneSignal#inappmessages"
                                  binaryMessenger:[registrar messenger]];

  [registrar
      addMethodCallDelegate:OSFlutterInAppMessages.sharedInstance
                    channel:OSFlutterInAppMessages.sharedInstance.channel];
}

- (void)handleMethodCall:(FlutterMethodCall *)call
                  result:(FlutterResult)result {
  if ([@"OneSignal#addTrigger" isEqualToString:call.method])
    [self addTriggers:call withResult:result];
  else if ([@"OneSignal#addTriggers" isEqualToString:call.method])
    [self addTriggers:call withResult:result];
  else if ([@"OneSignal#removeTrigger" isEqualToString:call.method])
    [self removeTrigger:call withResult:result];
  else if ([@"OneSignal#removeTriggers" isEqualToString:call.method])
    [self removeTriggers:call withResult:result];
  else if ([@"OneSignal#clearTriggers" isEqualToString:call.method])
    [self clearTriggers:call withResult:result];
  else if ([@"OneSignal#paused" isEqualToString:call.method])
    [self paused:call withResult:result];
  else if ([@"OneSignal#arePaused" isEqualToString:call.method])
    result(@([OneSignal.InAppMessages paused]));
  else if ([@"OneSignal#lifecycleInit" isEqualToString:call.method])
    [self lifecycleInit:call withResult:result];
  else
    result(FlutterMethodNotImplemented);
}

- (void)addTriggers:(FlutterMethodCall *)call withResult:(FlutterResult)result {
  NSDictionary *triggers = call.arguments;
  [OneSignal.InAppMessages addTriggers:triggers];
  result(nil);
}

- (void)removeTrigger:(FlutterMethodCall *)call
           withResult:(FlutterResult)result {
  NSString *key = call.arguments;
  [OneSignal.InAppMessages removeTrigger:key];
  result(nil);
}

- (void)removeTriggers:(FlutterMethodCall *)call
            withResult:(FlutterResult)result {
  NSArray *keys = call.arguments;
  [OneSignal.InAppMessages removeTriggers:keys];
  result(nil);
}

- (void)clearTriggers:(FlutterMethodCall *)call
           withResult:(FlutterResult)result {
  [OneSignal.InAppMessages clearTriggers];
  result(nil);
}

- (void)paused:(FlutterMethodCall *)call withResult:(FlutterResult)result {
  BOOL pause = [call.arguments boolValue];
  [OneSignal.InAppMessages paused:pause];
  result(nil);
}

- (void)lifecycleInit:(FlutterMethodCall *)call
           withResult:(FlutterResult)result {
  if (!inAppMessagesAvailable()) {
    result(nil);
    return;
  }
  [OneSignal.InAppMessages
      removeClickListener:OSFlutterInAppMessages.sharedInstance];
  [OneSignal.InAppMessages
      addClickListener:OSFlutterInAppMessages.sharedInstance];
  [OneSignal.InAppMessages
      removeLifecycleListener:OSFlutterInAppMessages.sharedInstance];
  [OneSignal.InAppMessages
      addLifecycleListener:OSFlutterInAppMessages.sharedInstance];
  result(nil);
}

#pragma mark In App Message Click

- (void)onClickInAppMessage:(OSInAppMessageClickEvent *_Nonnull)event {
  [self.channel invokeMethod:@"OneSignal#onClickInAppMessage"
                   arguments:clickEventJson(event)];
}

#pragma mark OSInAppMessageLifecycleListener
- (void)onWillDisplayInAppMessage:(OSInAppMessageWillDisplayEvent *)event {
  [self.channel invokeMethod:@"OneSignal#onWillDisplayInAppMessage"
                   arguments:messageEventJson(event.message)];
}

- (void)onDidDisplayInAppMessage:(OSInAppMessageDidDisplayEvent *)event {
  [self.channel invokeMethod:@"OneSignal#onDidDisplayInAppMessage"
                   arguments:messageEventJson(event.message)];
}

- (void)onWillDismissInAppMessage:(OSInAppMessageWillDismissEvent *)event {
  [self.channel invokeMethod:@"OneSignal#onWillDismissInAppMessage"
                   arguments:messageEventJson(event.message)];
}

- (void)onDidDismissInAppMessage:(OSInAppMessageDidDismissEvent *)event {
  [self.channel invokeMethod:@"OneSignal#onDidDismissInAppMessage"
                   arguments:messageEventJson(event.message)];
}

@end
