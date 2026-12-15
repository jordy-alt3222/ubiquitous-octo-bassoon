package dev.crtplayer

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Parcelable
import androidx.media3.common.MimeTypes

data class SubtitleSpec(val uri: Uri, val name: String?, val selected: Boolean)

/** Everything an external-player intent can tell us. */
data class PlaybackRequest(
    val uri: Uri,
    val mimeType: String?,          // already mapped to a Media3 MIME type, or null to infer
    val title: String?,
    val headers: Map<String, String>,
    val subtitles: List<SubtitleSpec>,
    val startPositionMs: Long,
)

/**
 * Parses ACTION_VIEW / ACTION_SEND intents from Stremio, browsers and file managers.
 * Understands the MX Player and VLC extras that Stremio and other apps already use
 * ("title", "headers", "subs", "subtitles_location", "position", "from_start"), and
 * Stremio's "M3U Playlist" hand-off.
 */
object IntentParser {

    private val HLS = setOf("application/x-mpegurl", "application/vnd.apple.mpegurl")
    private val M3U = setOf("audio/x-mpegurl", "audio/mpegurl")

    fun parse(context: Context, intent: Intent): PlaybackRequest? {
        @Suppress("DEPRECATION")
        var uri: Uri = when (intent.action) {
            Intent.ACTION_SEND -> intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            else -> intent.data
        } ?: return null

        var type = intent.type?.lowercase()
        if (type == null && uri.scheme == "content") type = context.contentResolver.getType(uri)?.lowercase()

        var title = intent.getStringExtra("title")
            ?: intent.getStringExtra(Intent.EXTRA_TITLE)
            ?: intent.getStringExtra("android.intent.extra.title")

        // Stremio "M3U Playlist": a local playlist file whose first entry is the real stream.
        val path = uri.path?.lowercase() ?: ""
        val looksLikeLocalPlaylist = (uri.scheme == "content" || uri.scheme == "file") &&
            (type in M3U || type in HLS || path.endsWith(".m3u") || path.endsWith(".m3u8"))
        var mime: String? = null
        if (looksLikeLocalPlaylist) {
            val text = runCatching {
                context.contentResolver.openInputStream(uri)?.use { it.readBytes().take(256 * 1024).toByteArray().decodeToString() }
            }.getOrNull()
            if (text != null && !text.contains("#EXT-X-")) {
                var entryTitle: String? = null
                for (raw in text.lineSequence()) {
                    val line = raw.trim()
                    if (line.startsWith("#EXTINF", ignoreCase = true)) entryTitle = line.substringAfter(',', "").ifBlank { null }
                    else if (line.isNotEmpty() && !line.startsWith("#")) {
                        uri = Uri.parse(line)
                        if (title == null) title = entryTitle
                        break
                    }
                }
            } else if (text != null) {
                mime = MimeTypes.APPLICATION_M3U8       // it is an HLS media playlist itself
            }
        } else {
            mime = when {
                type in HLS || (type in M3U && uri.scheme?.startsWith("http") == true) -> MimeTypes.APPLICATION_M3U8
                type == "application/dash+xml" -> MimeTypes.APPLICATION_MPD
                else -> null                            // "video/*" etc: let ExoPlayer sniff the container
            }
        }

        if (title == null) title = uri.lastPathSegment?.substringAfterLast('/')

        // MX Player style: String[] { "Key", "Value", "Key2", "Value2", ... }
        val headers = LinkedHashMap<String, String>()
        intent.getStringArrayExtra("headers")?.let { arr ->
            var i = 0
            while (i + 1 < arr.size) { headers[arr[i]] = arr[i + 1]; i += 2 }
        }

        val subs = ArrayList<SubtitleSpec>()
        @Suppress("DEPRECATION")
        val mxSubs: Array<Parcelable>? = intent.getParcelableArrayExtra("subs")
        @Suppress("DEPRECATION")
        val mxEnabled: Array<Parcelable>? = intent.getParcelableArrayExtra("subs.enable")
        val mxNames = intent.getStringArrayExtra("subs.name")
        mxSubs?.forEachIndexed { i, p ->
            val u = p as? Uri ?: return@forEachIndexed
            subs += SubtitleSpec(u, mxNames?.getOrNull(i), mxEnabled?.any { it == u } == true || (i == 0 && mxEnabled == null))
        }
        intent.getStringExtra("subtitles_location")?.let { subs += SubtitleSpec(Uri.parse(it), null, true) }

        val start = when {
            intent.getBooleanExtra("from_start", false) -> 0L
            intent.hasExtra("position") -> {
                val extras = intent.extras
                when (val v = extras?.get("position")) {
                    is Int -> v.toLong()
                    is Long -> v
                    else -> 0L
                }
            }
            else -> 0L
        }

        return PlaybackRequest(uri, mime, title, headers, subs, start.coerceAtLeast(0L))
    }

    fun subtitleMime(uri: Uri): String {
        val p = (uri.lastPathSegment ?: "").lowercase()
        return when {
            p.endsWith(".vtt") -> MimeTypes.TEXT_VTT
            p.endsWith(".ass") || p.endsWith(".ssa") -> MimeTypes.TEXT_SSA
            p.endsWith(".ttml") || p.endsWith(".dfxp") || p.endsWith(".xml") -> MimeTypes.APPLICATION_TTML
            else -> MimeTypes.APPLICATION_SUBRIP
        }
    }
}
