package com.opencar.browser

import android.net.Uri
import android.os.Bundle
import android.view.ViewGroup
import androidx.appcompat.app.AppCompatActivity
import androidx.media3.common.MediaItem
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView

class PlayerActivity : AppCompatActivity() {
    private var player: ExoPlayer? = null
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.decorView.setBackgroundColor(0xFF000000.toInt())
        val view = PlayerView(this).apply { layoutParams = ViewGroup.LayoutParams(-1, -1); setShowSubtitleButton(true) }
        setContentView(view)
        val uri: Uri = intent.data ?: Uri.parse(intent.getStringExtra("url") ?: run { finish(); return })
        player = ExoPlayer.Builder(this).build().also { it.setMediaItem(MediaItem.fromUri(uri)); it.prepare(); it.playWhenReady = true; view.player = it }
    }
    override fun onStop() { super.onStop(); player?.release(); player = null }
}
