package com.onesignal.flutter;

import com.onesignal.OneSignal;
import com.onesignal.debug.internal.logging.Logging;
import com.onesignal.inAppMessages.IInAppMessageClickEvent;
import com.onesignal.inAppMessages.IInAppMessageClickListener;
import com.onesignal.inAppMessages.IInAppMessageDidDismissEvent;
import com.onesignal.inAppMessages.IInAppMessageDidDisplayEvent;
import com.onesignal.inAppMessages.IInAppMessageLifecycleListener;
import com.onesignal.inAppMessages.IInAppMessageWillDismissEvent;
import com.onesignal.inAppMessages.IInAppMessageWillDisplayEvent;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;
import java.util.Collection;
import java.util.Map;
import org.json.JSONException;

public class OneSignalInAppMessages extends FlutterMessengerResponder
        implements MethodCallHandler, IInAppMessageClickListener, IInAppMessageLifecycleListener {
    private static OneSignalInAppMessages sharedInstance;

    // The SDK loads its modules by this class name, so it is stable and kept by R8.
    private static final boolean AVAILABLE = classExists("com.onesignal.inAppMessages.InAppMessagesModule");

    private static boolean classExists(String name) {
        try {
            Class.forName(name);
            return true;
        } catch (ClassNotFoundException e) {
            return false;
        }
    }

    public static OneSignalInAppMessages getSharedInstance() {
        if (sharedInstance == null) {
            sharedInstance = new OneSignalInAppMessages();
        }
        return sharedInstance;
    }

    private OneSignalInAppMessages() {}

    static void registerWith(BinaryMessenger messenger) {
        OneSignalInAppMessages controller = getSharedInstance();
        controller.bindChannelIfUnbound(messenger, "OneSignal#inappmessages", controller);
    }

    void onAttachedToActivity(BinaryMessenger activityMessenger) {
        rebindChannelToEngine(activityMessenger, "OneSignal#inappmessages", this);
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
        if (!AVAILABLE) {
            handleMethodCallWithoutModule(call, result);
            return;
        }
        if (call.method.contentEquals("OneSignal#addTrigger")) this.addTriggers(call, result);
        else if (call.method.contentEquals("OneSignal#addTriggers")) this.addTriggers(call, result);
        else if (call.method.contentEquals("OneSignal#removeTrigger")) this.removeTrigger(call, result);
        else if (call.method.contentEquals("OneSignal#removeTriggers")) this.removeTriggers(call, result);
        else if (call.method.contentEquals("OneSignal#clearTriggers")) this.clearTriggers(call, result);
        else if (call.method.contentEquals("OneSignal#arePaused"))
            replySuccess(result, OneSignal.getInAppMessages().getPaused());
        else if (call.method.contentEquals("OneSignal#paused")) this.paused(call, result);
        else if (call.method.contentEquals("OneSignal#lifecycleInit")) this.lifecycleInit(result);
        else replyNotImplemented(result);
    }

    private void handleMethodCallWithoutModule(MethodCall call, Result result) {
        // lifecycleInit runs on every initialize, so it must not warn.
        if (call.method.contentEquals("OneSignal#lifecycleInit")) {
            replySuccess(result, null);
            return;
        }
        Logging.warn(
                "OneSignal.InAppMessages call ignored: the in-app-messages module is excluded "
                        + "(ONESIGNAL_DISABLE_IN_APP_MESSAGES).",
                null);
        // No in-app messages can show without the module, matching the iOS SDK stub.
        replySuccess(result, call.method.contentEquals("OneSignal#arePaused") ? true : null);
    }

    @SuppressWarnings("unchecked")
    private void addTriggers(MethodCall call, Result result) {
        try {
            OneSignal.getInAppMessages().addTriggers((Map<String, String>) call.arguments);
            replySuccess(result, null);
        } catch (ClassCastException e) {
            replyError(
                    result,
                    "OneSignal",
                    "Add triggers failed with error: " + e.getMessage() + "\n" + e.getStackTrace(),
                    null);
        }
    }

    private void removeTrigger(MethodCall call, Result result) {
        OneSignal.getInAppMessages().removeTrigger((String) call.arguments);
        replySuccess(result, null);
    }

    @SuppressWarnings("unchecked")
    private void removeTriggers(MethodCall call, Result result) {
        try {
            OneSignal.getInAppMessages().removeTriggers((Collection<String>) call.arguments);
            replySuccess(result, null);
        } catch (ClassCastException e) {
            replyError(
                    result,
                    "OneSignal",
                    "Remove triggers for keys failed with error: " + e.getMessage() + "\n" + e.getStackTrace(),
                    null);
        }
    }

    private void clearTriggers(MethodCall call, Result result) {
        OneSignal.getInAppMessages().clearTriggers();
        replySuccess(result, null);
    }

    private void paused(MethodCall call, Result result) {
        OneSignal.getInAppMessages().setPaused((boolean) call.arguments);
        replySuccess(result, null);
    }

    public void lifecycleInit(Result result) {
        OneSignal.getInAppMessages().removeLifecycleListener(this);
        OneSignal.getInAppMessages().addLifecycleListener(this);
        OneSignal.getInAppMessages().removeClickListener(this);
        OneSignal.getInAppMessages().addClickListener(this);
        replySuccess(result, null);
    }

    @Override
    public void onClick(IInAppMessageClickEvent event) {
        try {
            invokeMethodOnUiThread(
                    "OneSignal#onClickInAppMessage", OneSignalSerializer.convertInAppMessageClickEventToMap(event));
        } catch (JSONException e) {
            e.getStackTrace();
            Logging.error(
                    "Encountered an error attempting to convert IInAppMessageClickEvent object to hash map:"
                            + e.toString(),
                    null);
        }
    }

    @Override
    public void onWillDisplay(IInAppMessageWillDisplayEvent event) {
        try {
            invokeMethodOnUiThread(
                    "OneSignal#onWillDisplayInAppMessage",
                    OneSignalSerializer.convertInAppMessageWillDisplayEventToMap(event));
        } catch (JSONException e) {
            e.getStackTrace();
            Logging.error(
                    "Encountered an error attempting to convert IInAppMessageWillDisplayEvent object to hash map:"
                            + e.toString(),
                    null);
        }
    }

    @Override
    public void onDidDisplay(IInAppMessageDidDisplayEvent event) {
        try {
            invokeMethodOnUiThread(
                    "OneSignal#onDidDisplayInAppMessage",
                    OneSignalSerializer.convertInAppMessageDidDisplayEventToMap(event));
        } catch (JSONException e) {
            e.getStackTrace();
            Logging.error(
                    "Encountered an error attempting to convert IInAppMessageDidDisplayEvent object to hash map:"
                            + e.toString(),
                    null);
        }
    }

    @Override
    public void onWillDismiss(IInAppMessageWillDismissEvent event) {
        try {
            invokeMethodOnUiThread(
                    "OneSignal#onWillDismissInAppMessage",
                    OneSignalSerializer.convertInAppMessageWillDismissEventToMap(event));
        } catch (JSONException e) {
            e.getStackTrace();
            Logging.error(
                    "Encountered an error attempting to convert IInAppMessageWillDismissEvent object to hash map:"
                            + e.toString(),
                    null);
        }
    }

    @Override
    public void onDidDismiss(IInAppMessageDidDismissEvent event) {
        try {
            invokeMethodOnUiThread(
                    "OneSignal#onDidDismissInAppMessage",
                    OneSignalSerializer.convertInAppMessageDidDismissEventToMap(event));
        } catch (JSONException e) {
            e.getStackTrace();
            Logging.error(
                    "Encountered an error attempting to convert IInAppMessageDidDismissEvent object to hash map:"
                            + e.toString(),
                    null);
        }
    }
}
