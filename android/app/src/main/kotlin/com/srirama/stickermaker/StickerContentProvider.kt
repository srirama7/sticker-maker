package com.srirama.stickermaker

import android.content.ContentProvider
import android.content.ContentValues
import android.content.UriMatcher
import android.content.res.AssetFileDescriptor
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.text.TextUtils
import java.io.File
import java.io.FileNotFoundException

class StickerContentProvider : ContentProvider() {

    companion object {
        const val AUTHORITY = "com.srirama.stickermaker.StickerContentProvider"

        private const val METADATA = 1
        private const val METADATA_CODE = 2
        private const val STICKERS = 3
        private const val STICKERS_ASSET = 4
        private const val STICKER_FILE = 5

        private val MATCHER = UriMatcher(UriMatcher.NO_MATCH).apply {
            addURI(AUTHORITY, "metadata", METADATA)
            addURI(AUTHORITY, "metadata/*", METADATA_CODE)
            addURI(AUTHORITY, "stickers/*", STICKERS)
            addURI(AUTHORITY, "stickers_asset/*/", STICKERS_ASSET)
            addURI(AUTHORITY, "stickers_asset/*/*", STICKER_FILE)
        }

        // Column names for metadata
        const val STICKER_PACK_IDENTIFIER_IN_QUERY = "sticker_pack_identifier"
        const val STICKER_PACK_NAME_IN_QUERY = "sticker_pack_name"
        const val STICKER_PACK_PUBLISHER_IN_QUERY = "sticker_pack_publisher"
        const val STICKER_PACK_ICON_IN_QUERY = "sticker_pack_icon"
        const val ANDROID_APP_DOWNLOAD_LINK_IN_QUERY = "android_play_store_link"
        const val IOS_APP_DOWNLOAD_LINK_IN_QUERY = "ios_app_download_link"
        const val PUBLISHER_EMAIL = "sticker_pack_publisher_email"
        const val PUBLISHER_WEBSITE = "sticker_pack_publisher_website"
        const val PRIVACY_POLICY_WEBSITE = "sticker_pack_privacy_policy_website"
        const val LICENSE_AGREEMENT_WEBSITE = "sticker_pack_license_agreement_website"
        const val IMAGE_DATA_VERSION = "image_data_version"
        const val AVOID_CACHE = "whatsapp_will_not_cache_stickers"
        const val ANIMATED_STICKER_PACK = "animated_sticker_pack"

        // Column names for stickers
        const val STICKER_FILE_NAME_IN_QUERY = "sticker_file_name"
        const val STICKER_FILE_EMOJI_IN_QUERY = "sticker_emoji"
    }

    private lateinit var stickerPackList: List<StickerPack>
    private var lastLoadTime: Long = 0
    private val CACHE_DURATION_MS = 0L

    override fun onCreate(): Boolean {
        stickerPackList = loadStickerPacks()
        lastLoadTime = System.currentTimeMillis()
        return true
    }

    private fun refreshStickerPacks() {
        val now = System.currentTimeMillis()
        if (now - lastLoadTime > CACHE_DURATION_MS) {
            stickerPackList = loadStickerPacks()
            lastLoadTime = now
        }
    }

    private fun loadStickerPacks(): List<StickerPack> {
        // Load sticker packs from Flutter's application documents directory
        // Flutter's getApplicationDocumentsDirectory() maps to <dataDir>/app_flutter/ on Android,
        // NOT context.filesDir (which is <dataDir>/files/)
        val context = context ?: return emptyList()
        val stickerDir = File(context.filesDir.parentFile, "app_flutter/stickers")

        if (!stickerDir.exists()) {
            return emptyList()
        }

        val packs = mutableListOf<StickerPack>()

        stickerDir.listFiles()?.forEach { packDir ->
            if (packDir.isDirectory) {
                val contentsFile = File(packDir, "contents.json")
                if (contentsFile.exists()) {
                    try {
                        val json = contentsFile.readText()
                        val pack = StickerPack.fromJson(json, packDir.absolutePath)
                        if (pack != null) {
                            packs.add(pack)
                        }
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }
                }
            }
        }

        return packs
    }

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?
    ): Cursor? {
        refreshStickerPacks()

        return when (MATCHER.match(uri)) {
            METADATA -> getAllStickerPacksMetadata()
            METADATA_CODE -> {
                val identifier = uri.lastPathSegment ?: return null
                getStickerPackMetadata(identifier)
            }
            STICKERS -> {
                val identifier = uri.lastPathSegment ?: return null
                getStickersForPack(identifier)
            }
            else -> throw IllegalArgumentException("Unknown URI: $uri")
        }
    }

    private fun getAllStickerPacksMetadata(): Cursor {
        val cursor = MatrixCursor(
            arrayOf(
                STICKER_PACK_IDENTIFIER_IN_QUERY,
                STICKER_PACK_NAME_IN_QUERY,
                STICKER_PACK_PUBLISHER_IN_QUERY,
                STICKER_PACK_ICON_IN_QUERY,
                ANDROID_APP_DOWNLOAD_LINK_IN_QUERY,
                IOS_APP_DOWNLOAD_LINK_IN_QUERY,
                PUBLISHER_EMAIL,
                PUBLISHER_WEBSITE,
                PRIVACY_POLICY_WEBSITE,
                LICENSE_AGREEMENT_WEBSITE,
                IMAGE_DATA_VERSION,
                AVOID_CACHE,
                ANIMATED_STICKER_PACK
            )
        )

        for (pack in stickerPackList) {
            cursor.addRow(
                arrayOf(
                    pack.identifier,
                    pack.name,
                    pack.publisher,
                    pack.trayImageFile,
                    "",  // Android download link
                    "",  // iOS download link
                    "",  // Publisher email
                    pack.publisherWebsite,
                    pack.privacyPolicyWebsite,
                    pack.licenseAgreementWebsite,
                    "1",  // Image data version
                    0,    // Don't avoid cache
                    if (pack.hasAnimatedStickers) 1 else 0
                )
            )
        }

        return cursor
    }

    private fun getStickerPackMetadata(identifier: String): Cursor? {
        val pack = stickerPackList.find { it.identifier == identifier } ?: return null

        val cursor = MatrixCursor(
            arrayOf(
                STICKER_PACK_IDENTIFIER_IN_QUERY,
                STICKER_PACK_NAME_IN_QUERY,
                STICKER_PACK_PUBLISHER_IN_QUERY,
                STICKER_PACK_ICON_IN_QUERY,
                ANDROID_APP_DOWNLOAD_LINK_IN_QUERY,
                IOS_APP_DOWNLOAD_LINK_IN_QUERY,
                PUBLISHER_EMAIL,
                PUBLISHER_WEBSITE,
                PRIVACY_POLICY_WEBSITE,
                LICENSE_AGREEMENT_WEBSITE,
                IMAGE_DATA_VERSION,
                AVOID_CACHE,
                ANIMATED_STICKER_PACK
            )
        )

        cursor.addRow(
            arrayOf(
                pack.identifier,
                pack.name,
                pack.publisher,
                pack.trayImageFile,
                "",
                "",
                "",
                pack.publisherWebsite,
                pack.privacyPolicyWebsite,
                pack.licenseAgreementWebsite,
                "1",
                0,
                if (pack.hasAnimatedStickers) 1 else 0
            )
        )

        return cursor
    }

    private fun getStickersForPack(identifier: String): Cursor? {
        val pack = stickerPackList.find { it.identifier == identifier } ?: return null

        val cursor = MatrixCursor(
            arrayOf(
                STICKER_FILE_NAME_IN_QUERY,
                STICKER_FILE_EMOJI_IN_QUERY
            )
        )

        for (sticker in pack.stickers) {
            cursor.addRow(
                arrayOf(
                    sticker.fileName,
                    TextUtils.join(",", sticker.emojis)
                )
            )
        }

        return cursor
    }

    override fun openAssetFile(uri: Uri, mode: String): AssetFileDescriptor? {
        refreshStickerPacks()

        val segments = uri.pathSegments
        if (segments.size < 3) {
            throw FileNotFoundException("Invalid URI: $uri")
        }

        val identifier = segments[1]
        val fileName = segments[2]

        val pack = stickerPackList.find { it.identifier == identifier }
            ?: throw FileNotFoundException("Sticker pack not found: $identifier")

        val file = File(pack.basePath, fileName)
        if (!file.exists()) {
            throw FileNotFoundException("Sticker file not found: $fileName")
        }

        return AssetFileDescriptor(
            ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY),
            0,
            AssetFileDescriptor.UNKNOWN_LENGTH
        )
    }

    override fun getType(uri: Uri): String {
        return when (MATCHER.match(uri)) {
            METADATA, METADATA_CODE -> "vnd.android.cursor.dir/vnd.$AUTHORITY.metadata"
            STICKERS -> "vnd.android.cursor.dir/vnd.$AUTHORITY.stickers"
            STICKERS_ASSET -> "image/png" // Tray icon is always PNG
            STICKER_FILE -> {
                val fileName = uri.lastPathSegment ?: ""
                if (fileName.endsWith(".png")) "image/png" else "image/webp"
            }
            else -> throw IllegalArgumentException("Unknown URI: $uri")
        }
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0
    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?): Int = 0
}

data class StickerPack(
    val identifier: String,
    val name: String,
    val publisher: String,
    val trayImageFile: String,
    val publisherWebsite: String,
    val privacyPolicyWebsite: String,
    val licenseAgreementWebsite: String,
    val stickers: List<Sticker>,
    val basePath: String,
    val animatedStickerPack: Boolean = false
) {
    val hasAnimatedStickers: Boolean
        get() = animatedStickerPack

    companion object {
        fun fromJson(json: String, basePath: String): StickerPack? {
            return try {
                val obj = org.json.JSONObject(json)
                val stickersArray = obj.getJSONArray("stickers")
                val stickers = mutableListOf<Sticker>()

                for (i in 0 until stickersArray.length()) {
                    val stickerObj = stickersArray.getJSONObject(i)
                    val emojisArray = stickerObj.getJSONArray("emojis")
                    val emojis = mutableListOf<String>()
                    for (j in 0 until emojisArray.length()) {
                        emojis.add(emojisArray.getString(j))
                    }
                    stickers.add(
                        Sticker(
                            fileName = stickerObj.getString("image_file"),
                            emojis = emojis
                        )
                    )
                }

                StickerPack(
                    identifier = obj.getString("identifier"),
                    name = obj.getString("name"),
                    publisher = obj.getString("publisher"),
                    trayImageFile = obj.getString("tray_image_file"),
                    publisherWebsite = obj.optString("publisher_website", ""),
                    privacyPolicyWebsite = obj.optString("privacy_policy_website", ""),
                    licenseAgreementWebsite = obj.optString("license_agreement_website", ""),
                    stickers = stickers,
                    basePath = basePath,
                    animatedStickerPack = obj.optBoolean("animated_sticker_pack", false)
                )
            } catch (e: Exception) {
                e.printStackTrace()
                null
            }
        }
    }
}

data class Sticker(
    val fileName: String,
    val emojis: List<String>
)
