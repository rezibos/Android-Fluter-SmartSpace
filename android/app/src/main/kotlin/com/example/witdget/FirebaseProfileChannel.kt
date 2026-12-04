package com.example.witdget

import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.database.DatabaseError
import com.google.firebase.database.FirebaseDatabase
import com.google.firebase.database.ServerValue
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class FirebaseProfileChannel {
    private val database by lazy { FirebaseDatabase.getInstance().reference }

    fun register(engine: FlutterEngine) {
        MethodChannel(
            engine.dartExecutor.binaryMessenger,
            "nekouse/firebase_profile",
        ).setMethodCallHandler { call, result ->
            val user = FirebaseAuth.getInstance().currentUser
            if (user == null) {
                result.error("UNAUTHENTICATED", "User is not signed in", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "getProfile" -> getProfile(user.uid, user.email.orEmpty(), result)
                "saveProfile" -> saveProfile(user.uid, call, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun getProfile(
        uid: String,
        authEmail: String,
        result: MethodChannel.Result,
    ) {
        database.child("users").child(uid).child("profile").get()
            .addOnSuccessListener { snapshot ->
                if (!snapshot.exists()) {
                    result.success(
                        mapOf(
                            "username" to defaultUsername(authEmail),
                            "phone" to "",
                        ),
                    )
                    return@addOnSuccessListener
                }
                val username = snapshot.child("username").getValue(String::class.java)
                val phone = snapshot.child("phone").getValue(String::class.java)
                if (username == null || phone == null) {
                    result.error("INVALID_PROFILE", "Profile data is invalid", null)
                } else {
                    result.success(mapOf("username" to username, "phone" to phone))
                }
            }
            .addOnFailureListener { error -> sendDatabaseError(error, result) }
    }

    private fun saveProfile(
        uid: String,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val username = call.argument<String>("username")?.trim().orEmpty()
        val phone = call.argument<String>("phone")?.trim().orEmpty()
        if (!isValidUsername(username) || !isValidPhone(phone)) {
            result.error("INVALID_PROFILE", "Profile fields are invalid", null)
            return
        }
        val value = mapOf(
            "username" to username,
            "phone" to phone,
            "updatedAt" to ServerValue.TIMESTAMP,
        )
        database.child("users").child(uid).child("profile").setValue(value)
            .addOnSuccessListener {
                result.success(mapOf("username" to username, "phone" to phone))
            }
            .addOnFailureListener { error -> sendDatabaseError(error, result) }
    }

    private fun isValidUsername(value: String) =
        value.length in 2..30 && Regex("^[A-Za-z0-9._-]+$").matches(value)

    private fun defaultUsername(authEmail: String): String {
        val value = authEmail.substringBefore('@')
            .replace(Regex("[^A-Za-z0-9._-]"), "_")
            .take(30)
        return value.takeIf { it.length >= 2 } ?: "user"
    }

    private fun isValidPhone(value: String) =
        value.length in 6..20 && Regex("^[0-9+() -]+$").matches(value)

    private fun sendDatabaseError(error: Exception, result: MethodChannel.Result) {
        val databaseError = DatabaseError.fromException(error)
        val code = if (databaseError.code == DatabaseError.PERMISSION_DENIED) {
            "PERMISSION_DENIED"
        } else {
            "DATABASE_ERROR"
        }
        result.error(code, "Firebase profile request failed", null)
    }
}
