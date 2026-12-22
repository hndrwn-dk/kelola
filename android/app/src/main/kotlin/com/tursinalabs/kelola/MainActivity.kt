package com.tursinalabs.kelola

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var links: MethodChannel? = null

    /** M60.2: `.kelola` files handed to Kelola (see IncomingFileReader). */
    private var incoming: MethodChannel? = null

    /** Read before Dart said `ready`; handed over in reply to it. */
    private var pendingFile: Map<String, Any>? = null
    private var dartReady = false
    private var restored = false

    override fun onCreate(savedInstanceState: Bundle?) {
        // A recreated activity keeps its launch intent: do not offer the
        // same file twice.
        restored = savedInstanceState != null
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(HardwareSignerPlugin())
        flutterEngine.plugins.add(AppLockPlugin())
        flutterEngine.plugins.add(KelolaWidgetPlugin())
        flutterEngine.plugins.add(TunnelPlugin())
        LegacyFleetWatchCleanup.run(applicationContext)
        flutterEngine.plugins.add(ShortcutsPlugin())
        flutterEngine.plugins.add(DevicePlugin())
        links = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.tursinalabs.kelola/links",
        )
        links?.setMethodCallHandler { call, result ->
            if (call.method == "get") {
                val launch = intent
                result.success(
                    if (IncomingFileReader.isFileIntent(launch)) null else launch?.data?.toString(),
                )
            } else {
                result.notImplemented()
            }
        }
        incoming = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.tursinalabs.kelola/incoming_file",
        )
        incoming?.setMethodCallHandler { call, result ->
            if (call.method == "ready") {
                dartReady = true
                result.success(pendingFile)
                pendingFile = null
            } else {
                result.notImplemented()
            }
        }
        if (!restored) {
            takeFile(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (IncomingFileReader.isFileIntent(intent)) {
            takeFile(intent)
            return
        }
        intent.data?.toString()?.let { links?.invokeMethod("opened", it) }
    }

    /**
     * Reads the file off the main thread, then hands it to Dart, which only
     * opens the import screen. Nothing is imported without the user.
     */
    private fun takeFile(intent: Intent?) {
        if (intent == null || !IncomingFileReader.isFileIntent(intent)) return
        val app = applicationContext
        Thread {
            val message = IncomingFileReader.read(app, intent)
            runOnUiThread {
                if (dartReady) {
                    incoming?.invokeMethod("received", message)
                } else {
                    pendingFile = message
                }
            }
        }.start()
    }
}
