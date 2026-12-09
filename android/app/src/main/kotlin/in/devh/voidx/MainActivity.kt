package `in`.devh.voidx

import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    // Share and PROCESS_TEXT logic lives in ShareHandlerActivity.kt.
    // This only forwards the launcher shortcut action (quick capture) to Dart.
    private var pendingAction: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingAction = actionFrom(intent)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "in.devh.voidx/launch")
            .setMethodCallHandler { call, result ->
                if (call.method == "takeAction") {
                    result.success(pendingAction)
                    pendingAction = null
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        actionFrom(intent)?.let { pendingAction = it }
    }

    private fun actionFrom(intent: Intent?): String? =
        if (intent?.action == "in.devh.voidx.QUICK_NOTE") "quick_note" else null
}
