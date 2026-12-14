package com.travelalarm.travel_alarm_app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private var tts: TextToSpeech? = null
    private var ttsReady = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tts = TextToSpeech(this, this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.travelalarm.travel_alarm_app/tts"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "speak" -> {
                    val text = call.argument<String>("text")
                        ?: "Wake up! Your destination is approaching!"
                    if (ttsReady) {
                        val attrs = AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                        tts?.setAudioAttributes(attrs)
                        val params = Bundle().apply {
                            putInt(
                                TextToSpeech.Engine.KEY_PARAM_STREAM,
                                AudioManager.STREAM_ALARM
                            )
                        }
                        tts?.speak(text, TextToSpeech.QUEUE_FLUSH, params, "travel_alarm_tts")
                    }
                    result.success(ttsReady)
                }
                "stop" -> {
                    tts?.stop()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.travelalarm.travel_alarm_app/audio"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getBluetoothAudioStatus" -> {
                    result.success(detectBluetoothAudioOutput())
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun detectBluetoothAudioOutput(): Map<String, Any> {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            ?: return mapOf(
                "hasAudioOutput" to false,
                "deviceName" to "",
                "isBleAudio" to false,
                "profileType" to "none",
                "speakerActive" to true
            )

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            @Suppress("DEPRECATION")
            val a2dpOn = audioManager.isBluetoothA2dpOn
            @Suppress("DEPRECATION")
            val scoOn = audioManager.isBluetoothScoOn
            return mapOf(
                "hasAudioOutput" to (a2dpOn || scoOn),
                "deviceName" to if (a2dpOn || scoOn) "Bluetooth Audio" else "",
                "isBleAudio" to false,
                "profileType" to if (a2dpOn) "A2DP" else if (scoOn) "SCO" else "none",
                "speakerActive" to true
            )
        }

        val outputs = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        for (dev in outputs) {
            val type = dev.type
            val isClassicBtAudio =
                type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                    type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO
            val isBleAudio = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                    type == AudioDeviceInfo.TYPE_BLE_SPEAKER ||
                    (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                        type == AudioDeviceInfo.TYPE_BLE_BROADCAST)
            } else {
                false
            }

            if (isClassicBtAudio || isBleAudio) {
                val name = dev.productName?.toString()?.trim().orEmpty()
                val profile = when (type) {
                    AudioDeviceInfo.TYPE_BLUETOOTH_A2DP -> "A2DP"
                    AudioDeviceInfo.TYPE_BLUETOOTH_SCO -> "SCO"
                    else -> "LE_AUDIO"
                }
                return mapOf(
                    "hasAudioOutput" to true,
                    "deviceName" to if (name.isNotEmpty()) name else "Bluetooth Audio Device",
                    "isBleAudio" to isBleAudio,
                    "profileType" to profile,
                    "speakerActive" to true
                )
            }
        }

        return mapOf(
            "hasAudioOutput" to false,
            "deviceName" to "",
            "isBleAudio" to false,
            "profileType" to "none",
            "speakerActive" to true
        )
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            tts?.language = Locale.US
            tts?.setSpeechRate(0.95f)
            ttsReady = true
        }
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        super.onDestroy()
    }
}
