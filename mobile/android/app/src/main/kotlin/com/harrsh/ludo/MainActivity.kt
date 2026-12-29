package com.harrsh.ludo

import android.media.AudioManager
import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A FragmentActivity, as enableEdgeToEdge needs an androidx activity.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Behind the system bars on every Android version, as Android 15 and later do by themselves. The screens keep clear of the bars (app_screen.dart).
        enableEdgeToEdge()
        // The volume keys set the sound of the game, also while nothing plays.
        volumeControlStream = AudioManager.STREAM_MUSIC
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ludo/integrity").setMethodCallHandler(PlayIntegrity(this))
    }
}
