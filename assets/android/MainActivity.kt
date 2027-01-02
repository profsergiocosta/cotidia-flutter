package org.lambdageo.cotidia

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * A notificação exibe o tempo com o cronômetro do próprio sistema.
 * O SQLite no Flutter continua sendo a única fonte de verdade.
 * Não requer serviço em primeiro plano nem despertador exato.
 */
class MainActivity : FlutterActivity() {
    private val channelId = "cotidia_estudo"
    private val notificationId = 4107
    private val permissionRequest = 4108
    private val launchExtra = "cotidia_open_timer"
    private var channel: MethodChannel? = null
    private var requestedOpen = false
    private var shareChannel: MethodChannel? = null
    private val sharedTexts = java.util.ArrayDeque<Map<String, String>>()
    private var lastData: Map<*, *>? = null

    private val manager: NotificationManager
        get() = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        consumeIntent(intent)
        shareChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cotidia/compartilhar")
        shareChannel?.setMethodCallHandler { call, result ->
            if (call.method == "consumeText") result.success(sharedTexts.pollFirst())
            else result.notImplemented()
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cotidia/links")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                } else {
                    val raw = call.arguments as? String
                    val uri = raw?.let { android.net.Uri.parse(it) }
                    if (uri == null || !uri.isHierarchical ||
                        (uri.scheme != "http" && uri.scheme != "https") ||
                        uri.host.isNullOrBlank() || !uri.userInfo.isNullOrEmpty()) {
                        result.error("invalid_url", "Endereço inválido.", null)
                    } else {
                        try {
                            // Android seleciona o app associado ao link ou o navegador padrão.
                            startActivity(Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE))
                            result.success(null)
                        } catch (_: ActivityNotFoundException) {
                            result.error("no_handler", "Nenhum aplicativo pode abrir o endereço.", null)
                        } catch (_: SecurityException) {
                            result.error("blocked_url", "O Android bloqueou a abertura.", null)
                        }
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cotidia/versao")
            .setMethodCallHandler { call, result ->
                if (call.method != "getVersion") {
                    result.notImplemented()
                } else {
                    try {
                        @Suppress("DEPRECATION")
                        val info = packageManager.getPackageInfo(packageName, 0)
                        @Suppress("DEPRECATION")
                        val code = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode
                            else info.versionCode.toLong()
                        val name = info.versionName
                        result.success(if (name.isNullOrBlank()) null else "$name (build $code)")
                    } catch (_: PackageManager.NameNotFoundException) {
                        result.error("version_unavailable", "Versão indisponível.", null)
                    }
                }
            }
        createChannel()
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cotidia/cronometro")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "show" -> {
                    lastData = call.arguments as? Map<*, *>
                    showTimer(requestPermission = true)
                    result.success(null)
                }
                "restore" -> {
                    lastData = call.arguments as? Map<*, *>
                    if (lastData == null) {
                        result.success("inactive")
                    } else if (!hasPermission() || !channelEnabled()) {
                        result.success("blocked")
                    } else {
                        try {
                            showTimer(requestPermission = false)
                            result.success("sent")
                        } catch (_: SecurityException) {
                            result.success("blocked")
                        }
                    }
                }
                "cancel" -> {
                    lastData = null
                    manager.cancel(notificationId)
                    result.success(null)
                }
                "consumeOpen" -> {
                    val open = requestedOpen
                    requestedOpen = false
                    result.success(open)
                }
                "settings" -> {
                    val settings = if (Build.VERSION.SDK_INT >= 26 && !hasPermission()) {
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    } else if (Build.VERSION.SDK_INT >= 26) {
                        Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            .putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
                    } else {
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            android.net.Uri.parse("package:$packageName"))
                    }
                    startActivity(settings)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun consumeIntent(incoming: Intent?) {
        if (incoming?.getBooleanExtra(launchExtra, false) == true) {
            requestedOpen = true
            incoming.removeExtra(launchExtra)
        }
        val key = when (incoming?.action) {
            Intent.ACTION_SEND -> Intent.EXTRA_TEXT
            Intent.ACTION_PROCESS_TEXT -> Intent.EXTRA_PROCESS_TEXT
            else -> null
        }
        if (key != null && incoming != null && incoming.type == "text/plain") {
            val text = try { incoming.getCharSequenceExtra(key)?.toString() }
                catch (_: RuntimeException) { null }
            if (!text.isNullOrBlank() && sharedTexts.size < 10) {
                val destino = try { incoming.getStringExtra(shareDestinationExtra) ?: "" }
                    catch (_: RuntimeException) { "" }
                val assunto = try { incoming.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString() ?: "" }
                    catch (_: RuntimeException) { "" }
                sharedTexts.addLast(mapOf("texto" to text.take(50001), "destino" to destino,
                    "assunto" to assunto.take(1000)))
            }
            incoming.removeExtra(key)
            incoming.removeExtra(shareDestinationExtra)
            incoming.removeExtra(Intent.EXTRA_SUBJECT)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        consumeIntent(intent)
        if (requestedOpen) channel?.invokeMethod("notificationTapped", null)
        if (sharedTexts.isNotEmpty()) shareChannel?.invokeMethod("sharedText", null)
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(channelId, "Cronômetro de estudo", NotificationManager.IMPORTANCE_LOW)
            channel.description = "Tempo da sessão de estudo em andamento"
            channel.setShowBadge(false)
            manager.createNotificationChannel(channel)
        }
    }

    private fun hasPermission(): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
        return Build.VERSION.SDK_INT < 24 || manager.areNotificationsEnabled()
    }

    private fun channelEnabled(): Boolean =
        Build.VERSION.SDK_INT < 26 ||
            manager.getNotificationChannel(channelId)?.importance != NotificationManager.IMPORTANCE_NONE

    // Ao voltar ao app, recupera uma notificação dispensada sem reiniciar o cronômetro.
    override fun onResume() {
        super.onResume()
        if (lastData != null && hasPermission() && channelEnabled()) {
            try {
                val presente = Build.VERSION.SDK_INT >= 23 &&
                    manager.activeNotifications.any { it.id == notificationId }
                if (!presente) showTimer(requestPermission = false)
            } catch (_: SecurityException) {
                // A permissão pode ter mudado enquanto o app estava em segundo plano.
            }
        }
    }

    private fun showTimer(requestPermission: Boolean) {
        val data = lastData ?: return
        if (!hasPermission()) {
            val prefs = getSharedPreferences("cotidia_notification", Context.MODE_PRIVATE)
            if (requestPermission && Build.VERSION.SDK_INT >= 33 &&
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
                !prefs.getBoolean("asked", false)) {
                prefs.edit().putBoolean("asked", true).apply()
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), permissionRequest)
            }
            return
        }
        if (!channelEnabled()) return
        val title = (data["titulo"] as? String)?.take(160) ?: "Sessão de estudo"
        val running = data["rodando"] == true
        val elapsed = ((data["segundos"] as? Number)?.toLong() ?: 0L).coerceIn(0L, 31536000L)
        val startedAt = (data["inicioContagemMs"] as? Number)?.toLong()
            ?: (System.currentTimeMillis() - elapsed * 1000)
        val open = Intent(this, MainActivity::class.java)
            .putExtra(launchExtra, true)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val pending = PendingIntent.getActivity(this, notificationId, open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val status = if (running) title
            else "Pausado • ${formatTime(elapsed)} • $title"
        val publicNotification = builder()
            .setSmallIcon(R.drawable.cotidia_notification)
            .setContentTitle("Cotidia · Sessão de estudo")
            .setContentText(if (running) "Cronômetro em andamento" else "Cronômetro pausado")
            .setShowWhen(false)
            .build()
        val notification = builder()
            .setSmallIcon(R.drawable.cotidia_notification)
            .setColor(0xFF1464B9.toInt())
            .setContentTitle(if (running) "Cotidia · Estudando" else "Cotidia · Pausado")
            .setContentText(status)
            .setStyle(Notification.BigTextStyle().bigText(status))
            .setContentIntent(pending)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_STOPWATCH)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(publicNotification)
            .setWhen(startedAt)
            .setUsesChronometer(running)
            .setShowWhen(running)
            .addAction(Notification.Action.Builder(
                android.R.drawable.ic_menu_view, "Abrir cronômetro", pending).build())
            .build()
        manager.notify(notificationId, notification)
    }

    @Suppress("DEPRECATION")
    private fun builder(): Notification.Builder {
        return if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, channelId)
        else Notification.Builder(this).setPriority(Notification.PRIORITY_LOW)
    }

    private fun formatTime(seconds: Long): String {
        val h = seconds / 3600
        val m = seconds / 60 % 60
        val s = seconds % 60
        return if (h > 0) String.format(Locale.ROOT, "%d:%02d:%02d", h, m, s)
            else String.format(Locale.ROOT, "%02d:%02d", m, s)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequest && grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            showTimer(requestPermission = false)
        }
    }
}


private const val shareDestinationExtra = "cotidia_share_destination"

/** Cada receptor tem seu próprio rótulo no menu Android e encaminha somente texto. */
abstract class CotidiaShareActivity : Activity() {
    protected abstract val destination: String

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        try {
            val key = when (intent.action) {
                Intent.ACTION_SEND -> Intent.EXTRA_TEXT
                Intent.ACTION_PROCESS_TEXT -> Intent.EXTRA_PROCESS_TEXT
                else -> null
            }
            val text = if (key != null && intent.type == "text/plain")
                intent.getCharSequenceExtra(key)?.toString() else null
            if (!text.isNullOrBlank()) {
                val assunto = intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()
                    ?: intent.getCharSequenceExtra(Intent.EXTRA_TITLE)?.toString() ?: ""
                val open = Intent(this, MainActivity::class.java)
                    .setAction(Intent.ACTION_SEND)
                    .setType("text/plain")
                    .putExtra(Intent.EXTRA_TEXT, text.take(50001))
                    .putExtra(shareDestinationExtra, destination)
                    .putExtra(Intent.EXTRA_SUBJECT, assunto.take(1000))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP)
                startActivity(open)
            }
        } catch (_: RuntimeException) {
            // Ignora intents inválidos; nenhum conteúdo é salvo.
        } finally {
            finish()
        }
    }
}

class ShareCardActivity : CotidiaShareActivity() {
    override val destination = "cartao"
}

class ShareNoteActivity : CotidiaShareActivity() {
    override val destination = "anotacao"
}

class ShareItemActivity : CotidiaShareActivity() {
    override val destination = "item"
}
