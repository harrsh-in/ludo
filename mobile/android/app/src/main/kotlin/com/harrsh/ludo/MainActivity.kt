package com.harrsh.ludo

import android.media.AudioManager
import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterFragmentActivity

// A FragmentActivity, as enableEdgeToEdge needs an androidx activity.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Behind the system bars on every Android version, as Android 15 and later do by themselves. The screens keep clear of the bars (app_screen.dart).
        enableEdgeToEdge()
        // The volume keys set the sound of the game, also while nothing plays.
        volumeControlStream = AudioManager.STREAM_MUSIC
    }
}
