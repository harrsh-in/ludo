package com.harrsh.ludo

import android.content.Context
import com.google.android.gms.tasks.Task
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.StandardIntegrityException
import com.google.android.play.core.integrity.StandardIntegrityManager.PrepareIntegrityTokenRequest
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityTokenProvider
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityTokenRequest
import com.google.android.play.core.integrity.model.StandardIntegrityErrorCode
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Asks Google Play for a proof that a request comes from this app. The other side is lib/core/online/play_integrity.dart.
class PlayIntegrity(private val context: Context) : MethodChannel.MethodCallHandler {
    private val manager by lazy { IntegrityManagerFactory.createStandard(context.applicationContext) }

    // Kept, as Google allows only a few preparations a minute.
    private var preparing: Task<StandardIntegrityTokenProvider>? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val cloudProject = requireNotNull(call.argument<Number>("cloudProject")).toLong()
        when (call.method) {
            "prepare" ->
                provider(cloudProject)
                    .addOnSuccessListener { result.success(null) }
                    .addOnFailureListener { fail(result, it) }
            "token" -> token(cloudProject, requireNotNull(call.argument("requestHash")), result, canRetry = true)
            else -> result.notImplemented()
        }
    }

    private fun provider(cloudProject: Long): Task<StandardIntegrityTokenProvider> =
        preparing
            ?: manager
                .prepareIntegrityToken(PrepareIntegrityTokenRequest.builder().setCloudProjectNumber(cloudProject).build())
                .also { task ->
                    preparing = task
                    task.addOnFailureListener { preparing = null }
                }

    private fun token(cloudProject: Long, requestHash: String, result: MethodChannel.Result, canRetry: Boolean) {
        provider(cloudProject)
            .addOnSuccessListener { provider ->
                provider
                    .request(StandardIntegrityTokenRequest.builder().setRequestHash(requestHash).build())
                    .addOnSuccessListener { result.success(it.token()) }
                    .addOnFailureListener {
                        // Google ends a provider after some time.
                        val isExpired = errorCode(it) == StandardIntegrityErrorCode.INTEGRITY_TOKEN_PROVIDER_INVALID
                        if (isExpired && canRetry) {
                            preparing = null
                            token(cloudProject, requestHash, result, canRetry = false)
                        } else {
                            fail(result, it)
                        }
                    }
            }.addOnFailureListener { fail(result, it) }
    }

    private fun errorCode(error: Exception) = (error as? StandardIntegrityException)?.errorCode

    private fun fail(result: MethodChannel.Result, error: Exception) {
        result.error((errorCode(error) ?: "unknown").toString(), null, null)
    }
}
