package com.daira.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(NotificationManager::class.java)
            if (mgr != null && mgr.getNotificationChannel("daira_default") == null) {
                val ch = NotificationChannel("daira_default", "دايرة", NotificationManager.IMPORTANCE_HIGH)
                ch.description = "رسايل وإشعارات دايرة"
                ch.enableVibration(true)
                mgr.createNotificationChannel(ch)
            }
        }
    }
    private var pending: Map<String, Any?>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "daira/bubble")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "canDraw" -> result.success(OverlayBubbleService.canDraw(this))
                "requestPermission" -> { OverlayBubbleService.requestPermission(this); result.success(null) }
                "show" -> {
                    val room = (call.argument<Int>("room")) ?: 0
                    val title = call.argument<String>("title") ?: ""
                    OverlayBubbleService.show(this, room, title)
                    result.success(null)
                }
                "hide" -> { OverlayBubbleService.hide(this); result.success(null) }
                else -> result.notImplemented()
            }
        }
        pending?.let { send(it) }
        pending = null
    }

    private fun send(args: Map<String, Any?>) {
        val ch = channel
        if (ch == null) pending = args else ch.invokeMethod("openRoom", args)
    }

    private fun fromIntent(intent: Intent?) {
        val room = intent?.getIntExtra("open_room", 0) ?: 0
        if (room > 0) send(mapOf("room" to room, "title" to (intent?.getStringExtra("open_room_title") ?: "")))
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        fromIntent(intent)
    }
}
