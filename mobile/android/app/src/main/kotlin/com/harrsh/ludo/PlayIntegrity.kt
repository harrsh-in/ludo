package com.harrsh.ludo

import android.app.Activity
import com.google.android.gms.tasks.Task
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.StandardIntegrityException
import com.google.android.play.core.integrity.StandardIntegrityManager.PrepareIntegrityTokenRequest
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityDialogRequest
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityDialogRequest.StandardIntegrityResponse
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityDialogRequest.StandardIntegrityResponse.ExceptionDetails
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityDialogRequest.StandardIntegrityResponse.TokenResponse
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityTokenProvider
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityTokenRequest
import com.google.android.play.core.integrity.model.IntegrityDialogTypeCode
import com.google.android.play.core.integrity.model.StandardIntegrityErrorCode
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Asks Google Play for a proof that a request comes from this app. The other side is lib/core/online/play_integrity.dart.
class PlayIntegrity(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val manager by lazy { IntegrityManagerFactory.createStandard(activity.applicationContext) }

    // Kept, as Google allows only a few preparations a minute.
    private var preparing: Task<StandardIntegrityTokenProvider>? = null

    // The last proof, or the failure that Google can fix, as its fix screen is shown for it.
    private var lastAnswer: StandardIntegrityResponse? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val cloudProject = requireNotNull(call.argument<Number>("cloudProject")).toLong()
        when (call.method) {
            "prepare" ->
                provider(cloudProject)
                    .addOnSuccessListener { result.success(null) }
                    .addOnFailureListener { fail(result, it) }
            "token" -> token(cloudProject, requireNotNull(call.argument("requestHash")), result, canRetry = true)
            "fix" -> showFix(requireNotNull(call.argument("fix")), result)
            else -> result.notImplemented()
        }
    }

    // Google's own screen, on which the player can fix what the server refused. Ends when it is closed.
    private fun showFix(fix: String, result: MethodChannel.Result) {
        val answer = lastAnswer ?: return result.success(null)
        val typeCode =
            when (fix) {
                "getIntegrity" -> IntegrityDialogTypeCode.GET_INTEGRITY
                "closeScreenApps" -> IntegrityDialogTypeCode.CLOSE_UNKNOWN_ACCESS_RISK
                "getStrongIntegrity" -> IntegrityDialogTypeCode.GET_STRONG_INTEGRITY
                else -> return result.notImplemented()
            }
        manager
            .showDialog(
                StandardIntegrityDialogRequest
                    .builder()
                    .setActivity(activity)
                    .setTypeCode(typeCode)
                    .setStandardIntegrityResponse(answer)
                    .build(),
            ).addOnSuccessListener { result.success(null) }
            .addOnFailureListener { fail(result, it) }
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
                    .addOnSuccessListener {
                        lastAnswer = TokenResponse(it)
                        result.success(it.token())
                    }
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
        lastAnswer = (error as? StandardIntegrityException)?.takeIf { it.isRemediable }?.let(::ExceptionDetails)
        result.error((errorCode(error) ?: "unknown").toString(), null, null)
    }
}
