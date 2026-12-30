package com.salahpath.app.salah_path

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import java.io.File

/**
 * Our own update through a PackageInstaller session, so that Android 12 and
 * newer can replace the app without asking (family.md §1-ج).
 */
object SelfInstall {
    /** Told "cancelled" or "failed"; success kills the app before anyone hears. */
    var onResult: (String) -> Unit = {}

    /** False when the session could not be handed to Android. */
    fun start(context: Context, apk: File): Boolean {
        val installer = context.packageManager.packageInstaller
        var id = -1
        return try {
            val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
            params.setAppPackageName(context.packageName)
            if (Build.VERSION.SDK_INT >= 31) {
                params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
            }
            id = installer.createSession(params)
            installer.openSession(id).use { session ->
                session.openWrite("base.apk", 0, apk.length()).use { out ->
                    apk.inputStream().use { it.copyTo(out) }
                    session.fsync(out)
                }
                // Android fills the status into the intent, so it must be mutable.
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
                val report = Intent(context, InstallResultReceiver::class.java)
                session.commit(PendingIntent.getBroadcast(context, id, report, flags).intentSender)
            }
            true
        } catch (_: Exception) {
            if (id != -1) runCatching { installer.abandonSession(id) }
            false
        }
    }
}

class InstallResultReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            // Android may still want a yes (older versions, or the phone's maker).
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                try {
                    context.startActivity(confirm!!.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                } catch (_: Exception) {
                    SelfInstall.onResult("failed")
                }
            }
            PackageInstaller.STATUS_SUCCESS -> {}
            PackageInstaller.STATUS_FAILURE_ABORTED -> SelfInstall.onResult("cancelled")
            else -> SelfInstall.onResult("failed")
        }
    }
}
