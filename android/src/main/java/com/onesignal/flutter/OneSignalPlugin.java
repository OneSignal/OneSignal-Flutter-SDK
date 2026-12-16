package com.onesignal.flutter;

import android.content.Context;
import androidx.annotation.NonNull;
import com.onesignal.OneSignal;
import com.onesignal.common.OneSignalWrapper;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;

/** OnesignalPlugin */
public class OneSignalPlugin extends FlutterMessengerResponder
        implements FlutterPlugin, MethodCallHandler, ActivityAware {

    public OneSignalPlugin() {}

    private void init(Context context, BinaryMessenger messenger) {
        this.context = context;
        this.messenger = messenger;
        OneSignalWrapper.setSdkType("flutter");
        // Keep in sync with pubspec.yaml version
        OneSignalWrapper.setSdkVersion("050900");

        channel = new MethodChannel(messenger, "OneSignal");
        channel.setMethodCallHandler(this);

        OneSignalDebug.registerWith(messenger);
        OneSignalLocation.registerWith(messenger);
        OneSignalSession.registerWith(messenger);
        OneSignalInAppMessages.registerWith(messenger);
        OneSignalUser.registerWith(messenger);
        OneSignalPushSubscription.registerWith(messenger);
        OneSignalNotifications.registerWith(messenger);
    }

    @Override
    public void onAttachedToEngine(@NonNull FlutterPlugin.FlutterPluginBinding flutterPluginBinding) {
        init(flutterPluginBinding.getApplicationContext(), flutterPluginBinding.getBinaryMessenger());
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPlugin.FlutterPluginBinding binding) {
        // #1138: pass the detaching engine's messenger so a background (FlutterFire)
        // engine detaching doesn't tear down the listener bound to the UI engine.
        OneSignalNotifications.getSharedInstance().onDetachedFromEngine(binding.getBinaryMessenger());
        OneSignalUser.getSharedInstance().onDetachedFromEngine(binding.getBinaryMessenger());
    }

    @Override
    public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
        this.context = binding.getActivity();
        rebindChannelsToActivityEngine();
    }

    @Override
    public void onDetachedFromActivity() {
        // #1138: unregister so the native SDK queues clicks until a new activity attaches.
        OneSignalNotifications.getSharedInstance().onDetachedFromActivity();
    }

    @Override
    public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
        this.context = binding.getActivity();
        rebindChannelsToActivityEngine();
    }

    /**
     * #1138: (re)bind the process-global singleton channels to the engine that
     * hosts the activity (the UI isolate), so native callbacks aren't routed to a
     * FlutterFire background engine that has no listeners.
     */
    private void rebindChannelsToActivityEngine() {
        OneSignalNotifications.getSharedInstance().onAttachedToActivity(this.messenger);
        OneSignalUser.getSharedInstance().onAttachedToActivity(this.messenger);
        OneSignalPushSubscription.getSharedInstance().onAttachedToActivity(this.messenger);
        OneSignalInAppMessages.getSharedInstance().onAttachedToActivity(this.messenger);
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        OneSignalNotifications.getSharedInstance().onDetachedFromActivity();
    }

    @Override
    public void onMethodCall(final MethodCall call, final Result result) {
        runOnBackgroundThread(result, new Runnable() {
            @Override
            public void run() {
                handleMethodCall(call, result);
            }
        });
    }

    private void handleMethodCall(MethodCall call, Result result) {
        if (call.method.contentEquals("OneSignal#initialize")) this.initWithContext(call, result);
        else if (call.method.contentEquals("OneSignal#consentRequired")) this.setConsentRequired(call, result);
        else if (call.method.contentEquals("OneSignal#consentGiven")) this.setConsentGiven(call, result);
        else if (call.method.contentEquals("OneSignal#login")) this.login(call, result);
        else if (call.method.contentEquals("OneSignal#updateUserJwt")) this.updateUserJwt(call, result);
        else if (call.method.contentEquals("OneSignal#logout")) this.logout(call, result);
        else replyNotImplemented(result);
    }

    private void initWithContext(MethodCall call, Result reply) {
        String appId = call.argument("appId");
        OneSignal.initWithContext(context, appId);
        replySuccess(reply, null);
    }

    private void setConsentRequired(MethodCall call, Result reply) {
        boolean required = call.argument("required");
        OneSignal.setConsentRequired(required);
        replySuccess(reply, null);
    }

    private void setConsentGiven(MethodCall call, Result reply) {
        boolean granted = call.argument("granted");
        OneSignal.setConsentGiven(granted);
        replySuccess(reply, null);
    }

    private void login(MethodCall call, Result result) {
        String externalId = call.argument("externalId");
        String jwt = call.argument("jwt");
        OneSignal.login(externalId, jwt);
        if (isUsable(jwt)) {
            OneSignalUser.getSharedInstance().clearPendingJwtInvalidated(externalId);
        }
        replySuccess(result, null);
    }

    private void updateUserJwt(MethodCall call, Result result) {
        String externalId = call.argument("externalId");
        String token = call.argument("token");
        if (!isUsable(externalId) || !isUsable(token)) {
            replySuccess(result, null);
            return;
        }
        OneSignal.updateUserJwt(externalId, token);
        OneSignalUser.getSharedInstance().clearPendingJwtInvalidated(externalId);
        replySuccess(result, null);
    }

    // Native updateUserJwt drops a value containing a NUL. Dart sends null in place of such a login JWT.
    private static boolean isUsable(String value) {
        return value != null && !value.isEmpty() && value.indexOf('\0') < 0;
    }

    private void logout(MethodCall call, Result result) {
        OneSignal.logout();
        replySuccess(result, null);
    }
}
