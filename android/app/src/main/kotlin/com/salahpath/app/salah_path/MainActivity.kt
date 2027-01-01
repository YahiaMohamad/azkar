package com.salahpath.app.salah_path

import android.Manifest
import android.content.ActivityNotFoundException
import android.provider.MediaStore
import kotlin.concurrent.thread
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var launchCategory: Int? = null
    private var permissionResult: MethodChannel.Result? = null
    private val account by lazy { Account(this) }
    private var imageResult: MethodChannel.Result? = null

    /** The system picker: no storage permission needed. */
    private fun pickImage(result: MethodChannel.Result) {
        imageResult?.success(null)
        imageResult = result
        val intent = if (Build.VERSION.SDK_INT >= 33) {
            Intent(MediaStore.ACTION_PICK_IMAGES)
        } else {
            Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE)
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent.setType("image/*"), PICK_IMAGE)
        } catch (_: ActivityNotFoundException) {
            imageResult = null
            result.success(null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_IMAGE) {
            @Suppress("DEPRECATION")
            return super.onActivityResult(requestCode, resultCode, data)
        }
        val result = imageResult ?: return
        imageResult = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) return result.success(null)
        thread {
            val encoded = Pictures.shrink(this, uri)
            runOnUiThread { result.success(encoded) }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        launchCategory = category(intent)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tumaanina/native")
        channel?.setMethodCallHandler(::handle)
        SelfInstall.onResult = { runOnUiThread { channel?.invokeMethod("installResult", it) } }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        category(intent)?.let { channel?.invokeMethod("openCategory", it) }
    }

    /** Shortcuts pass the extra as text, the widget and reminders as a number. */
    @Suppress("DEPRECATION")
    private fun category(intent: Intent?): Int? {
        // Coming back from "recents" must not reopen the old shortcut.
        if (intent == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        // Our other apps ask for a section by name (family.md §6).
        val id = BABS[intent.getStringExtra("bab")]
            ?: intent.extras?.get("category")?.toString()?.toIntOrNull()
        id?.let { Reminders.cancelShown(this, it) }
        return id
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "takeLaunchCategory" -> result.success(launchCategory.also { launchCategory = null })
            "keepScreenOn" -> {
                val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                result.success(null)
            }
            "share" -> {
                val send = Intent(Intent.ACTION_SEND).setType("text/plain")
                    .putExtra(Intent.EXTRA_TEXT, call.arguments as String)
                start(Intent.createChooser(send, null))
                result.success(null)
            }
            "openUrl" -> {
                view(call.arguments as String)
                result.success(null)
            }
            "openApp" -> {
                val launch = packageManager.getLaunchIntentForPackage(call.argument<String>("package")!!)
                if (launch != null) start(launch) else view(call.argument<String>("url")!!)
                result.success(null)
            }
            "installedVersion" -> result.success(installedVersion(call.arguments as String))
            "account" -> result.success(account.state())
            "signIn" -> account.signIn { result.success(it) }
            "signOut" -> {
                account.signOut()
                result.success(null)
            }
            "filesDir" -> result.success(filesDir.path)
            "device" -> result.success(
                "${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE}",
            )
            "phoneId" -> thread {
                val id = FamilyId.get(applicationContext)
                runOnUiThread { result.success(id) }
            }
            "pickImage" -> pickImage(result)
            "toJpeg" -> thread {
                val encoded = Pictures.shrink(call.arguments as ByteArray)
                runOnUiThread { result.success(encoded) }
            }
            "versionName" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
            "requestNotifications" -> requestNotifications(result)
            "setReminder" -> {
                Reminders.save(
                    this, call.argument("slot")!!, call.argument("on")!!, call.argument("minute")!!,
                    call.argument("title")!!, call.argument("body")!!, call.argument("category")!!,
                )
                result.success(true)
            }
            "updateWidget" -> {
                updateWidget(call.arguments as Map<*, *>)
                result.success(null)
            }
            "versionCode" -> {
                val info = packageManager.getPackageInfo(packageName, 0)
                @Suppress("DEPRECATION")
                val code = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode.toInt() else info.versionCode
                result.success(code)
            }
            "canInstall" -> result.success(Build.VERSION.SDK_INT < 26 || packageManager.canRequestPackageInstalls())
            "openInstallSettings" -> {
                if (Build.VERSION.SDK_INT >= 26) {
                    start(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                }
                result.success(null)
            }
            "download" -> download(
                call.argument("url")!!, call.argument("sha256")!!, call.argument<Number>("size")!!.toLong(),
                call.argument("package"), result,
            )
            "installSelf" -> thread {
                val started = SelfInstall.start(applicationContext, File(call.arguments as String))
                runOnUiThread { result.success(started) }
            }
            "install" -> {
                val apk = File(call.arguments as String)
                val uri = FileProvider.getUriForFile(this, "$packageName.files", apk)
                start(
                    Intent(Intent.ACTION_VIEW)
                        .setDataAndType(uri, "application/vnd.android.package-archive")
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
                )
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    /** 0 when the app is not on the phone. */
    @Suppress("DEPRECATION")
    private fun installedVersion(name: String): Long = try {
        val info = packageManager.getPackageInfo(name, 0)
        if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
    } catch (_: PackageManager.NameNotFoundException) {
        0L
    }

    private fun start(intent: Intent) {
        try {
            startActivity(intent)
        } catch (_: Exception) {
            // No app can handle it; there is nothing useful to do.
        }
    }

    private fun view(url: String) = start(Intent(Intent.ACTION_VIEW, Uri.parse(url)))

    private fun notificationsEnabled() =
        getSystemService(NotificationManager::class.java).areNotificationsEnabled()

    private fun requestNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(notificationsEnabled())
            return
        }
        permissionResult?.success(false)
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 7) return
        permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permissionResult = null
    }

    private fun updateWidget(data: Map<*, *>) {
        val edit = State.prefs(this).edit()
        data.forEach { (key, value) ->
            when (value) {
                is Int -> edit.putInt(key as String, value)
                is String -> edit.putString(key as String, value)
            }
        }
        edit.apply()
        listOf(1, 2).filter { State.finished(this, it) }.forEach { Reminders.cancelShown(this, it) }
        NowWidget.refresh(this)
    }

    /**
     * Downloads a release and checks its hash. [app] is null for our own update;
     * for one of our other apps the file must also be that package.
     */
    private fun download(url: String, sha256: String, size: Long, app: String?, result: MethodChannel.Result) {
        val dir = File(cacheDir, if (app == null) "updates" else "updates/family").apply {
            mkdirs()
            // Our own update keeps one file; the other apps keep one each.
            if (app == null) listFiles()?.forEach { it.delete() }
        }
        if (size > 0 && dir.usableSpace < size * 2) {
            result.error("space", null, null)
            return
        }
        val out = File(dir, if (app == null) "tumaanina.apk" else "$app.apk")
        Thread {
            var failure: String? = null
            try {
                val digest = MessageDigest.getInstance("SHA-256")
                val connection = URL(url).openConnection() as HttpURLConnection
                connection.connectTimeout = 15_000
                connection.readTimeout = 30_000
                try {
                    if (connection.responseCode !in 200..299) throw IOException("HTTP")
                    val total = connection.contentLength.toLong().takeIf { it > 0 } ?: size
                    connection.inputStream.use { input ->
                        out.outputStream().use { output ->
                            val buffer = ByteArray(64 * 1024)
                            var done = 0L
                            var shown = 0.0
                            while (true) {
                                val n = input.read(buffer)
                                if (n < 0) break
                                output.write(buffer, 0, n)
                                digest.update(buffer, 0, n)
                                done += n
                                val progress = if (total > 0) (done.toDouble() / total).coerceAtMost(1.0) else 0.0
                                if (progress - shown >= 0.01) {
                                    shown = progress
                                    runOnUiThread {
                                        if (app == null) {
                                            channel?.invokeMethod("downloadProgress", progress)
                                        } else {
                                            channel?.invokeMethod(
                                                "familyProgress", mapOf("package" to app, "progress" to progress),
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }
                } finally {
                    connection.disconnect()
                }
                val got = digest.digest().joinToString("") { "%02x".format(it) }
                if (!got.equals(sha256, ignoreCase = true)) {
                    failure = "hash"
                } else if (packageManager.getPackageArchiveInfo(out.path, 0)?.packageName != (app ?: packageName)) {
                    failure = "package"
                }
            } catch (_: Exception) {
                failure = "network"
            }
            runOnUiThread {
                if (failure == null) {
                    result.success(out.path)
                } else {
                    out.delete()
                    result.error(failure!!, null, null)
                }
            }
        }.start()
    }

    companion object {
        private const val PICK_IMAGE = 4101
        private val BABS = mapOf("morning" to 1, "evening" to 2, "after_prayer" to 9)

        fun open(context: Context, category: Int): Intent =
            Intent(context, MainActivity::class.java)
                .setAction("tumaanina.OPEN.$category")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra("category", category)
    }
}
