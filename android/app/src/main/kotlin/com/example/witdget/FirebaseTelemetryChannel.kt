package com.example.witdget

import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.database.DataSnapshot
import com.google.firebase.database.DatabaseError
import com.google.firebase.database.FirebaseDatabase
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class FirebaseTelemetryChannel {
    private val database by lazy { FirebaseDatabase.getInstance().reference }

    fun register(engine: FlutterEngine) {
        MethodChannel(
            engine.dartExecutor.binaryMessenger,
            "nekouse/firebase_telemetry",
        ).setMethodCallHandler { call, result ->
            if (FirebaseAuth.getInstance().currentUser == null) {
                result.error("UNAUTHENTICATED", "User is not signed in", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "getLatest" -> getLatest(result)
                "getHistory" -> {
                    val fromMs = call.argument<Number>("fromMs")?.toLong()
                    val toMs = call.argument<Number>("toMs")?.toLong()
                    if (fromMs == null || toMs == null || fromMs > toMs) {
                        result.error("INVALID_RANGE", "Invalid history range", null)
                    } else {
                        getHistory(fromMs, toMs, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getLatest(result: MethodChannel.Result) {
        database.child("devices/hub-utama/latest").get()
            .addOnSuccessListener { snapshot ->
                val value = snapshot.platformValue()
                if (value == null) {
                    result.error("NO_DATA", "Latest sensor data is missing", null)
                } else {
                    result.success(value)
                }
            }
            .addOnFailureListener { error -> sendDatabaseError(error, result) }
    }

    private fun getHistory(
        fromMs: Long,
        toMs: Long,
        result: MethodChannel.Result,
    ) {
        database.child("devices/hub-utama/history")
            .orderByChild("timestamp")
            .startAt(fromMs.toDouble())
            .endAt(toMs.toDouble())
            .get()
            .addOnSuccessListener { snapshot ->
                result.success(snapshot.children.mapNotNull { it.platformValue() })
            }
            .addOnFailureListener { error -> sendDatabaseError(error, result) }
    }

    private fun DataSnapshot.platformValue(): Any? = when {
        !exists() -> null
        hasChildren() -> children.associate { child ->
            child.key.orEmpty() to child.platformValue()
        }
        else -> value
    }

    private fun sendDatabaseError(error: Exception, result: MethodChannel.Result) {
        val databaseError = DatabaseError.fromException(error)
        val code = if (databaseError.code == DatabaseError.PERMISSION_DENIED) {
            "PERMISSION_DENIED"
        } else {
            "DATABASE_ERROR"
        }
        result.error(code, "Firebase database request failed", null)
    }
}
