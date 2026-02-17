package com.srirama.stickermaker

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.srirama.stickermaker/whatsapp"
    private val DEVICE_INFO_CHANNEL = "com.srirama.stickermaker/device_info"
    private val ADD_PACK_REQUEST_CODE = 200

    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Device info channel for SDK version detection
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_INFO_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getSdkVersion" -> result.success(Build.VERSION.SDK_INT)
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isWhatsAppInstalled" -> {
                    result.success(isPackageInstalled(WHATSAPP_PACKAGE))
                }
                "isWhatsAppBusinessInstalled" -> {
                    result.success(isPackageInstalled(WHATSAPP_BUSINESS_PACKAGE))
                }
                "addStickerPackToWhatsApp" -> {
                    val identifier = call.argument<String>("identifier")
                    val name = call.argument<String>("name")
                    val useWhatsAppBusiness = call.argument<Boolean>("useWhatsAppBusiness") ?: false

                    if (identifier == null || name == null) {
                        result.error("INVALID_ARGS", "Missing identifier or name", null)
                        return@setMethodCallHandler
                    }

                    pendingResult = result
                    addStickerPackToWhatsApp(identifier, name, useWhatsAppBusiness)
                }
                "isStickerPackAdded" -> {
                    val identifier = call.argument<String>("identifier")
                    if (identifier == null) {
                        result.error("INVALID_ARGS", "Missing identifier", null)
                        return@setMethodCallHandler
                    }
                    result.success(isStickerPackAdded(identifier))
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            packageManager.getPackageInfo(packageName, PackageManager.GET_ACTIVITIES)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun addStickerPackToWhatsApp(identifier: String, name: String, useWhatsAppBusiness: Boolean) {
        val targetPackage = if (useWhatsAppBusiness) WHATSAPP_BUSINESS_PACKAGE else WHATSAPP_PACKAGE

        if (!isPackageInstalled(targetPackage)) {
            pendingResult?.error("WHATSAPP_NOT_INSTALLED", "WhatsApp is not installed", null)
            pendingResult = null
            return
        }

        val intent = Intent().apply {
            action = "com.whatsapp.intent.action.ENABLE_STICKER_PACK"
            putExtra(EXTRA_STICKER_PACK_ID, identifier)
            putExtra(EXTRA_STICKER_PACK_AUTHORITY, StickerContentProvider.AUTHORITY)
            putExtra(EXTRA_STICKER_PACK_NAME, name)
            setPackage(targetPackage)
        }

        try {
            startActivityForResult(intent, ADD_PACK_REQUEST_CODE)
        } catch (e: ActivityNotFoundException) {
            pendingResult?.error("ACTIVITY_NOT_FOUND", "Could not open WhatsApp", null)
            pendingResult = null
        }
    }

    private fun isStickerPackAdded(identifier: String): Boolean {
        return isStickerPackAddedToWhatsApp(identifier, WHATSAPP_PACKAGE) ||
               isStickerPackAddedToWhatsApp(identifier, WHATSAPP_BUSINESS_PACKAGE)
    }

    private fun isStickerPackAddedToWhatsApp(identifier: String, whatsAppPackage: String): Boolean {
        if (!isPackageInstalled(whatsAppPackage)) return false

        val authority = when (whatsAppPackage) {
            WHATSAPP_BUSINESS_PACKAGE -> WHATSAPP_BUSINESS_STICKER_AUTHORITY
            else -> WHATSAPP_STICKER_AUTHORITY
        }
        val uri = Uri.parse("content://$authority/metadata/$identifier")

        return try {
            val cursor = contentResolver.query(uri, null, null, null, null)
            cursor?.use { it.count > 0 } ?: false
        } catch (e: Exception) {
            false
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == ADD_PACK_REQUEST_CODE) {
            when (resultCode) {
                Activity.RESULT_OK -> {
                    pendingResult?.success(mapOf("success" to true))
                }
                Activity.RESULT_CANCELED -> {
                    val error = data?.getStringExtra("validation_error")
                    if (error != null) {
                        pendingResult?.error("VALIDATION_ERROR", error, null)
                    } else {
                        pendingResult?.error("USER_CANCELLED", "User cancelled the operation", null)
                    }
                }
                else -> {
                    pendingResult?.error("UNKNOWN_ERROR", "Unknown error occurred", null)
                }
            }
            pendingResult = null
        }
    }

    companion object {
        const val WHATSAPP_PACKAGE = "com.whatsapp"
        const val WHATSAPP_BUSINESS_PACKAGE = "com.whatsapp.w4b"
        const val EXTRA_STICKER_PACK_ID = "sticker_pack_id"
        const val EXTRA_STICKER_PACK_AUTHORITY = "sticker_pack_authority"
        const val EXTRA_STICKER_PACK_NAME = "sticker_pack_name"
        const val WHATSAPP_STICKER_AUTHORITY = "com.whatsapp.provider.sticker_packs"
        const val WHATSAPP_BUSINESS_STICKER_AUTHORITY = "com.whatsapp.w4b.provider.sticker_packs"
    }
}
