package ir.sharif.mp.campuslife

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

private const val CHANNEL_ID = "campuslife_reminders"
private const val PREFS = "reminders"

/** Schedules local reminders with AlarmManager (no server, no extra library). */
object Reminders {
    fun replaceAll(context: Context, items: List<*>) {
        val list = JSONArray()
        for (item in items) {
            val map = item as? Map<*, *> ?: continue
            list.put(
                JSONObject()
                    .put("id", (map["id"] as Number).toInt())
                    .put("at", (map["at"] as Number).toLong())
                    .put("title", map["title"] as? String ?: "")
                    .put("body", map["body"] as? String ?: "")
            )
        }
        cancelAll(context)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putString("list", list.toString()).apply()
        scheduleSaved(context)
    }

    /** Also used after a reboot, because Android forgets alarms then. */
    fun scheduleSaved(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        for (item in saved(context)) {
            val at = item.getLong("at")
            if (at <= now) continue
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(context, item))
        }
    }

    private fun cancelAll(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (item in saved(context)) alarms.cancel(pending(context, item))
    }

    private fun saved(context: Context): List<JSONObject> {
        val text = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString("list", null) ?: return emptyList()
        val array = JSONArray(text)
        return List(array.length()) { array.getJSONObject(it) }
    }

    private fun pending(context: Context, item: JSONObject): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java)
            .putExtra("id", item.getInt("id"))
            .putExtra("title", item.getString("title"))
            .putExtra("body", item.getString("body"))
        return PendingIntent.getBroadcast(
            context, item.getInt("id"), intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            Reminders.scheduleSaved(context)
            return
        }
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "CampusLife", NotificationManager.IMPORTANCE_HIGH)
            )
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE
        )
        builder.setSmallIcon(R.drawable.ic_stat_campus)
            .setContentTitle(intent.getStringExtra("title"))
            .setContentText(intent.getStringExtra("body"))
            .setContentIntent(open)
            .setAutoCancel(true)
        manager.notify(intent.getIntExtra("id", 0), builder.build())
    }
}
