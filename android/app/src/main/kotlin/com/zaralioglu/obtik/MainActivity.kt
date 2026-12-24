package com.zaralioglu.obtik

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var obdBridge: ObdTransportBridge? = null
    private var appUpdateBridge: AppUpdateBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        obdBridge = ObdTransportBridge(
            activity = this,
            messenger = flutterEngine.dartExecutor.binaryMessenger
        )
        appUpdateBridge = AppUpdateBridge(
            activity = this,
            messenger = flutterEngine.dartExecutor.binaryMessenger
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (obdBridge?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    @Deprecated("FlutterActivity onActivityResult köprüsü")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (obdBridge?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        appUpdateBridge?.dispose()
        appUpdateBridge = null
        obdBridge?.dispose()
        obdBridge = null
        super.onDestroy()
    }
}
