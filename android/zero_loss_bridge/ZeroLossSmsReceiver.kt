package com.osvah.mypulse.sms

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Telephony

/**
 * Layer 1 (Real-Time) + Layer 3 (Inbox Catch-Up) for Android zero-skip capture.
 * Add RECEIVE_SMS and READ_SMS permissions in AndroidManifest.xml and register
 * this receiver with action android.provider.Telephony.SMS_RECEIVED.
 *
 * Persist every incoming SMS immediately into local SQLite BEFORE parsing
 * so zero messages are lost even if the Flutter engine is killed.
 */
class ZeroLossSmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        for (sms in messages) {
            val sender = sms.originatingAddress ?: "UNKNOWN"
            val body = sms.messageBody ?: continue
            val ts = sms.timestampMillis
            // Queue into SharedPreferences/SQLite raw inbox buffer for Flutter to ingest
            val prefs = context.getSharedPreferences("mypulse_raw_sms_queue", Context.MODE_PRIVATE)
            val existing = prefs.getStringSet("pending", emptySet())?.toMutableSet() ?: mutableSetOf()
            existing.add("$ts|$sender|$body")
            prefs.edit().putStringSet("pending", existing).apply()
        }
    }

    companion object {
        fun readInboxSince(context: Context, sinceMillis: Long): List<Triple<Long, String, String>> {
            val results = mutableListOf<Triple<Long, String, String>>()
            val cursor = context.contentResolver.query(
                Uri.parse("content://sms/inbox"),
                arrayOf("date", "address", "body"),
                "date > ?",
                arrayOf(sinceMillis.toString()),
                "date ASC"
            )
            cursor?.use {
                val dateIdx = it.getColumnIndexOrThrow("date")
                val addrIdx = it.getColumnIndexOrThrow("address")
                val bodyIdx = it.getColumnIndexOrThrow("body")
                while (it.moveToNext()) {
                    results.add(
                        Triple(
                            it.getLong(dateIdx),
                            it.getString(addrIdx) ?: "UNKNOWN",
                            it.getString(bodyIdx) ?: ""
                        )
                    )
                }
            }
            return results
        }
    }
}
