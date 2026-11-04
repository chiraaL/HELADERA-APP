package com.heladera.heladera_app

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var soundPool: SoundPool? = null
    private var popSoundId = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        soundPool = SoundPool.Builder()
            .setMaxStreams(2)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            .build()
        popSoundId = soundPool?.load(this, R.raw.pop, 1) ?: 0

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.heladera.heladera_app/sound",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "playPop" -> {
                    if (popSoundId != 0) {
                        soundPool?.play(popSoundId, 0.8f, 0.8f, 1, 0, 1.0f)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }
}
