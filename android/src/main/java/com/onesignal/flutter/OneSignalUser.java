package com.onesignal.flutter;

import com.onesignal.IUserJwtInvalidatedListener;
import com.onesignal.OneSignal;
import com.onesignal.UserJwtInvalidatedEvent;
import com.onesignal.debug.internal.logging.Logging;
import com.onesignal.user.state.IUserStateObserver;
import com.onesignal.user.state.UserChangedState;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;
import java.util.HashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import org.json.JSONException;

public class OneSignalUser extends FlutterMessengerResponder
        implements MethodCallHandler, IUserStateObserver, IUserJwtInvalidatedListener {
    private static OneSignalUser sharedInstance;

    public static OneSignalUser getSharedInstance() {
        if (sharedInstance == null) {
            sharedInstance = new OneSignalUser();
        }
        return sharedInstance;
    }

    // Native Android fires each invalidation once, unlike iOS which replays pending asks to new
    // listeners. Kept until a token is stored so a hot restart or listener re-add still sees it.
    private final LinkedHashSet<String> pendingJwtInvalidated = new LinkedHashSet<>();
    private boolean jwtInvalidatedListenerRegistered;
    // Guarded by pendingJwtInvalidated. A send to a detached engine is dropped, so skip it.
    private boolean engineDetached;

    private OneSignalUser() {}

    static void registerWith(BinaryMessenger messenger) {
        OneSignalUser controller = getSharedInstance();
        controller.bindChannelIfUnbound(messenger, "OneSignal#user", controller);
    }

    void onAttachedToActivity(BinaryMessenger activityMessenger) {
        synchronized (pendingJwtInvalidated) {
            boolean rebound = rebindChannelToEngine(activityMessenger, "OneSignal#user", this);
            boolean wasDetached = engineDetached;
            engineDetached = false;
            // Dart may have subscribed before the channel moved to this engine, so that replay went nowhere.
            if (rebound || wasDetached) sendPendingJwtInvalidated();
        }
    }

    void onDetachedFromEngine(BinaryMessenger detachingMessenger) {
        synchronized (pendingJwtInvalidated) {
            // A background engine detaching leaves the bound UI engine live.
            if (detachingMessenger != null && detachingMessenger != this.messenger) return;
            engineDetached = true;
        }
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
        if (call.method.contentEquals("OneSignal#setLanguage")) this.setLanguage(call, result);
        else if (call.method.contentEquals("OneSignal#getOnesignalId")) this.getOnesignalId(call, result);
        else if (call.method.contentEquals("OneSignal#getExternalId")) this.getExternalId(call, result);
        else if (call.method.contentEquals("OneSignal#addAliases")) this.addAliases(call, result);
        else if (call.method.contentEquals("OneSignal#removeAliases")) this.removeAliases(call, result);
        else if (call.method.contentEquals("OneSignal#addEmail")) this.addEmail(call, result);
        else if (call.method.contentEquals("OneSignal#removeEmail")) this.removeEmail(call, result);
        else if (call.method.contentEquals("OneSignal#addSms")) this.addSms(call, result);
        else if (call.method.contentEquals("OneSignal#removeSms")) this.removeSms(call, result);
        else if (call.method.contentEquals("OneSignal#addTags")) this.addTags(call, result);
        else if (call.method.contentEquals("OneSignal#removeTags")) this.removeTags(call, result);
        else if (call.method.contentEquals("OneSignal#getTags")) this.getTags(call, result);
        else if (call.method.contentEquals("OneSignal#lifecycleInit")) this.lifecycleInit(result);
        else if (call.method.contentEquals("OneSignal#trackEvent")) this.trackEvent(call, result);
        else if (call.method.contentEquals("OneSignal#addJwtInvalidatedListener"))
            this.addJwtInvalidatedListener(result);
        else replyNotImplemented(result);
    }

    private void setLanguage(MethodCall call, Result result) {
        String language = call.argument("language");
        OneSignal.getUser().setLanguage(language);
        replySuccess(result, null);
    }

    private void lifecycleInit(Result result) {
        OneSignal.getUser().removeObserver(this);
        OneSignal.getUser().addObserver(this);
        registerJwtInvalidatedListener();
        replySuccess(result, null);
    }

    private void getOnesignalId(MethodCall call, Result result) {
        String onesignalId = OneSignal.getUser().getOnesignalId();
        if (onesignalId.isEmpty()) {
            onesignalId = null;
        }
        replySuccess(result, onesignalId);
    }

    private void getExternalId(MethodCall call, Result result) {
        String externalId = OneSignal.getUser().getExternalId();
        if (externalId.isEmpty()) {
            externalId = null;
        }
        replySuccess(result, externalId);
    }

    @SuppressWarnings("unchecked")
    private void addAliases(MethodCall call, Result result) {
        try {
            OneSignal.getUser().addAliases((Map<String, String>) call.arguments);
            replySuccess(result, null);
        } catch (ClassCastException e) {
            replyError(
                    result,
                    "OneSignal",
                    "addAliases failed with error: " + e.getMessage() + "\n" + e.getStackTrace(),
                    null);
        }
    }

    @SuppressWarnings("unchecked")
    private void removeAliases(MethodCall call, Result result) {
        try {
            OneSignal.getUser().removeAliases((List<String>) call.arguments);
            replySuccess(result, null);
        } catch (ClassCastException e) {
            replyError(
                    result,
                    "OneSignal",
                    "removeAliases failed with error: " + e.getMessage() + "\n" + e.getStackTrace(),
                    null);
        }
    }

    private void addEmail(MethodCall call, Result result) {
        OneSignal.getUser().addEmail((String) call.arguments);
        replySuccess(result, null);
    }

    private void removeEmail(MethodCall call, Result result) {
        OneSignal.getUser().removeEmail((String) call.arguments);
        replySuccess(result, null);
    }

    private void addSms(MethodCall call, Result result) {
        OneSignal.getUser().addSms((String) call.arguments);
        replySuccess(result, null);
    }

    private void removeSms(MethodCall call, Result result) {
        OneSignal.getUser().removeSms((String) call.arguments);
        replySuccess(result, null);
    }

    @SuppressWarnings("unchecked")
    private void addTags(MethodCall call, Result result) {
        try {
            OneSignal.getUser().addTags((Map<String, String>) call.arguments);
            replySuccess(result, null);
        } catch (ClassCastException e) {
            replyError(
                    result,
                    "OneSignal",
                    "addTags failed with error: " + e.getMessage() + "\n" + e.getStackTrace(),
                    null);
        }
    }

    @SuppressWarnings("unchecked")
    private void removeTags(MethodCall call, Result result) {
        try {
            OneSignal.getUser().removeTags((List<String>) call.arguments);
            replySuccess(result, null);
        } catch (ClassCastException e) {
            replyError(
                    result,
                    "OneSignal",
                    "deleteTags failed with error: " + e.getMessage() + "\n" + e.getStackTrace(),
                    null);
        }
    }

    private void getTags(MethodCall call, Result result) {
        replySuccess(result, OneSignal.getUser().getTags());
    }

    private void trackEvent(MethodCall call, Result result) {
        String name = call.argument("name");
        Map<String, Object> properties = call.argument("properties");
        OneSignal.getUser().trackEvent(name, properties);
        replySuccess(result, null);
    }

    @Override
    public void onUserStateChange(UserChangedState userChangedState) {
        try {
            invokeMethodOnUiThread(
                    "OneSignal#onUserStateChange", OneSignalSerializer.convertOnUserStateChange(userChangedState));
        } catch (JSONException e) {
            e.getStackTrace();
            Logging.error(
                    "Encountered an error attempting to convert UserChangedState object to hash map:" + e.toString(),
                    null);
        }
    }

    private synchronized void registerJwtInvalidatedListener() {
        if (jwtInvalidatedListenerRegistered) return;
        try {
            OneSignal.addUserJwtInvalidatedListener(this);
        } catch (IllegalStateException e) {
            // Native throws before init has started; lifecycleInit registers once it runs.
            Logging.debug("JWT invalidated listener deferred until OneSignal is initialized", null);
            return;
        }
        jwtInvalidatedListenerRegistered = true;
    }

    private void addJwtInvalidatedListener(Result result) {
        registerJwtInvalidatedListener();
        synchronized (pendingJwtInvalidated) {
            sendPendingJwtInvalidated();
        }
        replySuccess(result, null);
    }

    void clearPendingJwtInvalidated(String externalId) {
        if (externalId == null) return;
        synchronized (pendingJwtInvalidated) {
            pendingJwtInvalidated.remove(externalId);
        }
    }

    @Override
    public void onUserJwtInvalidated(UserJwtInvalidatedEvent event) {
        String externalId = event.getExternalId();
        synchronized (pendingJwtInvalidated) {
            pendingJwtInvalidated.add(externalId);
            sendJwtInvalidated(externalId);
        }
    }

    private void sendPendingJwtInvalidated() {
        for (String externalId : pendingJwtInvalidated) {
            sendJwtInvalidated(externalId);
        }
    }

    private void sendJwtInvalidated(String externalId) {
        if (engineDetached) return;
        HashMap<String, Object> hash = new HashMap<>();
        hash.put("externalId", externalId);
        invokeMethodOnUiThread("OneSignal#onUserJwtInvalidated", hash);
    }
}
