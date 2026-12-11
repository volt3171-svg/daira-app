package com.daira.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.animation.ValueAnimator
import android.graphics.LinearGradient
import android.graphics.PixelFormat
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.RectF
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import kotlin.math.abs
import kotlin.math.min

/// أيقونة عايمة فوق كل التطبيقات: تدوس عليها تفتح غرفة الصوت،
/// ودوسة مطوّلة تقفلها.
class OverlayBubbleService : Service() {

    companion object {
        private const val CH_ID = "daira_bubble"
        private const val NOTIF_ID = 4711
        var isShowing = false
            private set

        fun canDraw(ctx: Context): Boolean =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) Settings.canDrawOverlays(ctx) else true

        fun requestPermission(ctx: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(ctx)) {
                val i = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:" + ctx.packageName))
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(i)
            }
        }

        fun show(ctx: Context, room: Int, title: String) {
            val i = Intent(ctx, OverlayBubbleService::class.java)
                .putExtra("room", room).putExtra("title", title)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i) else ctx.startService(i)
        }

        fun hide(ctx: Context) {
            ctx.stopService(Intent(ctx, OverlayBubbleService::class.java))
        }
    }

    private var wm: WindowManager? = null
    private var bubble: View? = null
    private var params: WindowManager.LayoutParams? = null
    private var room = 0
    private var title = ""

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        startForeground(NOTIF_ID, notification())
    }

    private fun notification(): Notification {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CH_ID) == null) {
                nm.createNotificationChannel(NotificationChannel(CH_ID, "أيقونة غرفة الصوت", NotificationManager.IMPORTANCE_LOW))
            }
        }
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java)
            .putExtra("open_room", room).putExtra("open_room_title", title),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val b: Notification.Builder =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(this, CH_ID)
            else Notification.Builder(this)
        return b.setContentTitle("إنت في غرفة صوت")
            .setContentText("دوس ترجع للغرفة")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentIntent(open)
            .setOngoing(true)
            .build()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "hide") { stopSelf(); return START_NOT_STICKY }
        room = intent?.getIntExtra("room", room) ?: room
        title = intent?.getStringExtra("title") ?: title
        if (!canDraw(this)) { stopSelf(); return START_NOT_STICKY }
        if (bubble == null) addBubble()
        return START_STICKY
    }

    private fun addBubble() {
        val size = (84 * resources.displayMetrics.density).toInt()
        val v = BubbleView(this)
        val p = WindowManager.LayoutParams(
            size, size,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        )
        p.gravity = Gravity.TOP or Gravity.START
        p.x = (16 * resources.displayMetrics.density).toInt()
        p.y = (resources.displayMetrics.heightPixels * 0.55).toInt()
        var startX = 0
        var startY = 0
        var touchX = 0f
        var touchY = 0f
        var moved = false
        var downAt = 0L
        var closed = false
        v.setOnTouchListener { _, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> {
                    startX = p.x; startY = p.y; touchX = e.rawX; touchY = e.rawY
                    moved = false; closed = false; downAt = System.currentTimeMillis(); true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (e.rawX - touchX).toInt(); val dy = (e.rawY - touchY).toInt()
                    if (abs(dx) > 12 || abs(dy) > 12) moved = true
                    p.x = startX + dx; p.y = startY + dy
                    wm?.updateViewLayout(v, p)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    val held = System.currentTimeMillis() - downAt
                    if (!moved && held > 600) { closed = true; stopSelf() }
                    else if (!moved) openRoom()
                    true
                }
                else -> false
            }
        }
        wm?.addView(v, p)
        bubble = v
        params = p
        isShowing = true
    }

    private fun openRoom() {
        val i = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            putExtra("open_room", room)
            putExtra("open_room_title", title)
        }
        startActivity(i)
    }

    override fun onDestroy() {
        bubble?.let { runCatching { wm?.removeView(it) } }
        bubble = null
        isShowing = false
        super.onDestroy()
    }
}

/// الأيقونة العايمة: دايرة خضرا بتدرّج زي زرار المايك في الغرفة،
/// حواليها هالة ناعمة، ومايك غامق في النص.
class BubbleView(ctx: Context) : View(ctx) {
    private val d = resources.displayMetrics.density
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val glow = Paint(Paint.ANTI_ALIAS_FLAG)
    private val rim = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 1.5f * d
        color = Color.parseColor("#33FFFFFF")
    }
    private val ink = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 2.6f * d
        strokeCap = Paint.Cap.ROUND
        color = Color.parseColor("#04241B")
    }
    private val inkFill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
        color = Color.parseColor("#04241B")
    }
    private var t = 0f
    private val pulse = ValueAnimator.ofFloat(0f, 1f).apply {
        duration = 2200
        repeatCount = ValueAnimator.INFINITE
        repeatMode = ValueAnimator.REVERSE
        addUpdateListener { t = it.animatedValue as Float; invalidate() }
        start()
    }

    override fun onDraw(canvas: Canvas) {
        val cx = width / 2f
        val cy = height / 2f
        val r = 30f * d
        val haloR = r + 12f * d
        glow.shader = RadialGradient(cx, cy, haloR,
            intArrayOf(Color.argb((0.28f + 0.12f * t) * 255, 31, 179, 134), Color.TRANSPARENT),
            floatArrayOf(0.62f, 1f), Shader.TileMode.CLAMP)
        canvas.drawCircle(cx, cy, haloR, glow)
        fill.shader = LinearGradient(cx, cy - r, cx, cy + r,
            Color.parseColor("#2FD3A0"), Color.parseColor("#1FB386"), Shader.TileMode.CLAMP)
        canvas.drawCircle(cx, cy, r, fill)
        canvas.drawCircle(cx, cy, r - 0.75f * d, rim)
        // مايك
        val capW = 9f * d
        val capH = 17f * d
        val rect = RectF(cx - capW / 2, cy - capH / 2 - 2 * d, cx + capW / 2, cy + capH / 2 - 2 * d)
        canvas.drawRoundRect(rect, capW / 2, capW / 2, inkFill)
        val arc = RectF(cx - 9f * d, cy - 7f * d, cx + 9f * d, cy + 10f * d)
        canvas.drawArc(arc, 0f, 180f, false, ink)
        canvas.drawLine(cx, cy + 10f * d, cx, cy + 15f * d, ink)
    }

    override fun onDetachedFromWindow() {
        pulse.cancel()
        super.onDetachedFromWindow()
    }
}
