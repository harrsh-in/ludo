package com.harrsh.ludo

import android.media.AudioManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The volume keys set the sound of the game, also while nothing plays.
        volumeControlStream = AudioManager.STREAM_MUSIC
    }
}
