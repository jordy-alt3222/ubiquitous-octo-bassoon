package dev.crtplayer

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Bundle
import android.text.InputType
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** Launcher: pick a local video or paste a URL. Stremio launches PlayerActivity directly. */
class MainActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val d = resources.displayMetrics.density
        fun dp(v: Int) = (v * d).toInt()

        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), dp(56), dp(24), dp(32))
        }
        col.addView(TextView(this).apply {
            text = "CRT Player"; textSize = 28f; setTextColor(0xFF39D98A.toInt())
        })
        col.addView(TextView(this).apply {
            text = "Every frame is drawn through a multi-pass CRT shader (scanlines, phosphor mask, " +
                "halation, bloom, curvature) tuned for the Pixel 10."
            setTextColor(Color.LTGRAY); textSize = 14f; setPadding(0, dp(8), 0, dp(24))
        })
        col.addView(Button(this).apply {
            text = "Open a video on this phone"; isAllCaps = false
            setOnClickListener {
                @Suppress("DEPRECATION")
                startActivityForResult(
                    Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("video/*"),
                    REQ_PICK,
                )
            }
        })
        val url = EditText(this).apply {
            hint = "https://... stream or video URL"
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_URI
            setTextColor(Color.WHITE); setHintTextColor(Color.GRAY)
        }
        col.addView(url, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(24) })
        col.addView(Button(this).apply {
            text = "Play URL"; isAllCaps = false
            setOnClickListener {
                val u = url.text.toString().trim()
                if (u.isNotEmpty()) startActivity(Intent(this@MainActivity, PlayerActivity::class.java).setAction(Intent.ACTION_VIEW).setData(Uri.parse(u)))
            }
        })
        col.addView(TextView(this).apply {
            text = "Using it with Stremio\n\n" +
                "1. Stremio > Settings > Player > Play in external player: choose \"Let Android choose\" (or M3U Playlist).\n" +
                "2. Pick a stream. When Android asks, choose CRT Player (\"Always\" to skip the prompt).\n\n" +
                "In the player: tap to show controls. Preset cycles CRT types, CRT on/off compares with " +
                "plain video, and Tune adjusts scanlines, mask, curvature and glow."
            setTextColor(Color.LTGRAY); textSize = 14f; setPadding(0, dp(32), 0, 0)
        })

        setContentView(ScrollView(this).apply { setBackgroundColor(0xFF101418.toInt()); addView(col) })
    }

    @Deprecated("Platform API; fine for a single picker")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        val uri = data?.data ?: return
        if (requestCode != REQ_PICK || resultCode != RESULT_OK) return
        startActivity(
            Intent(this, PlayerActivity::class.java)
                .setAction(Intent.ACTION_VIEW)
                .setDataAndType(uri, contentResolver.getType(uri) ?: "video/*")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
    }

    companion object { private const val REQ_PICK = 1 }
}
