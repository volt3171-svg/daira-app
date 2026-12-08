package com.daira.app

import android.content.ContentValues
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// بتقرأ لينك الدعوة dayra://join?c=CODE وتبعته للتطبيق، سواء فتحت التطبيق أو كان شغال.
class MainActivity : FlutterActivity() {
    private var pending: String? = null
    private var channel: MethodChannel? = null

    private fun codeFrom(intent: Intent?): String? {
        val data: Uri = intent?.data ?: return null
        if (data.scheme != "dayra") return null
        return data.getQueryParameter("c")
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pending = codeFrom(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val c = codeFrom(intent)
        if (c != null) {
            val ch = channel
            if (ch != null) ch.invokeMethod("join", c) else pending = c
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "daira/link")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            if (call.method == "initial") {
                result.success(pending)
                pending = null
            } else {
                result.notImplemented()
            }
        }

        // حفظ صورة في معرض الموبايل من غير أي مكتبة خارجية
        val gallery = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "daira/gallery")
        gallery.setMethodCallHandler { call, result ->
            if (call.method != "save") { result.notImplemented(); return@setMethodCallHandler }
            val bytes = call.argument<ByteArray>("bytes")
            val name = call.argument<String>("name") ?: "daira_${System.currentTimeMillis()}.jpg"
            if (bytes == null) { result.error("no_bytes", "مفيش بيانات", null); return@setMethodCallHandler }
            try {
                val mime = when {
                    name.endsWith(".png", true) -> "image/png"
                    name.endsWith(".webp", true) -> "image/webp"
                    else -> "image/jpeg"
                }
                val saved: String?
                if (Build.VERSION.SDK_INT >= 29) {
                    val values = ContentValues().apply {
                        put(MediaStore.Images.Media.DISPLAY_NAME, name)
                        put(MediaStore.Images.Media.MIME_TYPE, mime)
                        put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Daira")
                        put(MediaStore.Images.Media.IS_PENDING, 1)
                    }
                    val resolver = contentResolver
                    val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                    if (uri == null) { result.error("insert_failed", "مش قادر أحفظ", null); return@setMethodCallHandler }
                    resolver.openOutputStream(uri)?.use { it.write(bytes) }
                    values.clear()
                    values.put(MediaStore.Images.Media.IS_PENDING, 0)
                    resolver.update(uri, values, null, null)
                    saved = uri.toString()
                } else {
                    val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "Daira")
                    if (!dir.exists()) dir.mkdirs()
                    val f = File(dir, name)
                    f.writeBytes(bytes)
                    MediaScannerConnection.scanFile(this, arrayOf(f.absolutePath), arrayOf(mime), null)
                    saved = f.absolutePath
                }
                result.success(saved)
            } catch (e: Exception) {
                result.error("save_failed", e.message, null)
            }
        }
    }
}
