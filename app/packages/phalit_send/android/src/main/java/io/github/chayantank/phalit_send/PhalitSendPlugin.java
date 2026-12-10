package io.github.chayantank.phalit_send;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;

import androidx.annotation.NonNull;
import androidx.core.content.FileProvider;

import java.io.File;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Channel "phalit/send" (app/lib/platform/share.dart):
 * - sendFile {path, mime, package?, email?, subject?}: ACTION_SEND with the file (from cache/phalit_send). With a
 *   package, straight to that app (false when it is not installed); with an e-mail, to the e-mail apps with the address
 *   filled in; else the system share sheet. Android has no public way to attach a file to one contact's chat: the app
 *   that receives it asks for the contact.
 * - view {uri}: ACTION_VIEW (a wa.me chat link); false when no app takes it.
 */
public class PhalitSendPlugin implements FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private MethodChannel channel;
    private Context context;
    private Activity activity;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "phalit/send");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
    }

    @Override
    public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
        activity = binding.getActivity();
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        activity = null;
    }

    @Override
    public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
        activity = binding.getActivity();
    }

    @Override
    public void onDetachedFromActivity() {
        activity = null;
    }

    /** Starts the intent from the activity (Back returns here), else as a new task; false when no app takes it. */
    private boolean start(Intent i) {
        try {
            if (activity != null) {
                activity.startActivity(i);
            } else {
                context.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            }
            return true;
        } catch (ActivityNotFoundException e) {
            return false;
        }
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        try {
            switch (call.method) {
                case "sendFile": {
                    String path = call.argument("path");
                    String mime = call.argument("mime");
                    String pkg = call.argument("package");
                    String email = call.argument("email");
                    String subject = call.argument("subject");
                    Uri uri = FileProvider.getUriForFile(context, context.getPackageName() + ".phalit_send", new File(path));
                    Intent send = new Intent(Intent.ACTION_SEND)
                            .setType(mime)
                            .putExtra(Intent.EXTRA_STREAM, uri)
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                    // the read grant travels with the clip data, through the chooser too
                    send.setClipData(ClipData.newRawUri("", uri));
                    if (subject != null) send.putExtra(Intent.EXTRA_SUBJECT, subject);
                    if (pkg != null) {
                        result.success(start(send.setPackage(pkg)));
                        return;
                    }
                    if (email != null) {
                        send.putExtra(Intent.EXTRA_EMAIL, new String[] {email});
                        // e-mail apps only (those that take mailto:; the system asks which when there are several);
                        // with none, the share sheet. Started directly: a chooser never fails, so it would hide "none".
                        Intent mail = new Intent(send);
                        mail.setSelector(new Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")));
                        if (start(mail)) {
                            result.success(true);
                            return;
                        }
                    }
                    result.success(start(Intent.createChooser(send, null)));
                    return;
                }
                case "view": {
                    String u = call.argument("uri");
                    result.success(start(new Intent(Intent.ACTION_VIEW, Uri.parse(u))));
                    return;
                }
                default:
                    result.notImplemented();
            }
        } catch (Exception e) {
            result.error("send", e.toString(), null);
        }
    }
}
