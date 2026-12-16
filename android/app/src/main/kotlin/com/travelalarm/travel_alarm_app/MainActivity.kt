package com.travelalarm.travel_alarm_app

import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.view.Surface
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var navChannel: MethodChannel? = null
    private var audioChannel: MethodChannel? = null
    private var audioDeviceCallback: AudioDeviceCallback? = null
    private var compassListener: SensorEventListener? = null
    private var compassSink: EventChannel.EventSink? = null
    private var pendingExitRequest = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (intent?.action == NavigationNotificationHelper.ACTION_REQUEST_EXIT_NAVIGATION) {
            pendingExitRequest = true
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == NavigationNotificationHelper.ACTION_REQUEST_EXIT_NAVIGATION) {
            pendingExitRequest = true
            navChannel?.invokeMethod("onExitNavigationRequested", null)
        }
    }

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
                    val useBluetoothMedia = call.argument<Boolean>("useBluetoothMedia") ?: false
                    if (ttsReady) {
                        val attrs = AudioAttributes.Builder()
                            .setUsage(
                                if (useBluetoothMedia) AudioAttributes.USAGE_MEDIA
                                else AudioAttributes.USAGE_ALARM
                            )
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                        tts?.setAudioAttributes(attrs)
                        val params = Bundle().apply {
                            putInt(
                                TextToSpeech.Engine.KEY_PARAM_STREAM,
                                if (useBluetoothMedia) AudioManager.STREAM_MUSIC
                                else AudioManager.STREAM_ALARM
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

        audioChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.travelalarm.travel_alarm_app/audio"
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "getBluetoothAudioStatus" -> {
                        result.success(detectBluetoothAudioOutput())
                    }
                    else -> result.notImplemented()
                }
            }
        }
        registerAudioDeviceWatcher()

        navChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.travelalarm.travel_alarm_app/navigation_notification"
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "showNavigationNotification" -> {
                        val instruction = call.argument<String>("instruction") ?: "Arrivio Navigation"
                        val metaLine = call.argument<String>("metaLine") ?: ""
                        val progress = call.argument<Int>("progress") ?: 0
                        NavigationNotificationHelper.showNavigationNotification(
                            this@MainActivity,
                            instruction,
                            metaLine,
                            progress
                        )
                        result.success(true)
                    }
                    "cancelNavigationNotification" -> {
                        NavigationNotificationHelper.cancelNavigationNotification(this@MainActivity)
                        result.success(true)
                    }
                    "consumePendingExitRequest" -> {
                        val pending = pendingExitRequest
                        pendingExitRequest = false
                        result.success(pending)
                    }
                    "openWazeNavigation" -> {
                        val lat = call.argument<Double>("lat")
                        val lon = call.argument<Double>("lon")
                        if (lat != null && lon != null) {
                            val wazeUri = Uri.parse("https://waze.com/ul?ll=$lat,$lon&navigate=yes")
                            val intent = Intent(Intent.ACTION_VIEW, wazeUri).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            try {
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.travelalarm.travel_alarm_app/compass"
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                compassSink = events
                startCompassSensor()
            }

            override fun onCancel(arguments: Any?) {
                stopCompassSensor()
                compassSink = null
            }
        })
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
                "speakerActive" to !(a2dpOn || scoOn)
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
                    "speakerActive" to false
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

    private fun registerAudioDeviceWatcher() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        audioDeviceCallback?.let { audioManager.unregisterAudioDeviceCallback(it) }
        val callback = object : AudioDeviceCallback() {
            override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>?) {
                audioChannel?.invokeMethod("onBluetoothAudioChanged", detectBluetoothAudioOutput())
            }

            override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>?) {
                audioChannel?.invokeMethod("onBluetoothAudioChanged", detectBluetoothAudioOutput())
            }
        }
        audioDeviceCallback = callback
        audioManager.registerAudioDeviceCallback(callback, Handler(Looper.getMainLooper()))
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            tts?.language = Locale.US
            tts?.setSpeechRate(0.95f)
            ttsReady = true
        }
    }

    private fun startCompassSensor() {
        val sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        stopCompassSensor()

        val rotationVector = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val magnet = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

        val gravity = FloatArray(3)
        val geomagnetic = FloatArray(3)
        var hasGravity = false
        var hasGeomagnetic = false
        var lastAccuracy = SensorManager.SENSOR_STATUS_ACCURACY_HIGH

        val listener = object : SensorEventListener {
            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
                lastAccuracy = accuracy
            }

            override fun onSensorChanged(event: SensorEvent?) {
                if (event == null || compassSink == null) return
                val rotationMatrix = FloatArray(9)
                var ready = false

                when (event.sensor.type) {
                    Sensor.TYPE_ROTATION_VECTOR -> {
                        SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                        ready = true
                    }
                    Sensor.TYPE_ACCELEROMETER -> {
                        System.arraycopy(event.values, 0, gravity, 0, 3)
                        hasGravity = true
                        if (hasGeomagnetic) {
                            ready = SensorManager.getRotationMatrix(rotationMatrix, null, gravity, geomagnetic)
                        }
                    }
                    Sensor.TYPE_MAGNETIC_FIELD -> {
                        System.arraycopy(event.values, 0, geomagnetic, 0, 3)
                        hasGeomagnetic = true
                        if (hasGravity) {
                            ready = SensorManager.getRotationMatrix(rotationMatrix, null, gravity, geomagnetic)
                        }
                    }
                }

                if (!ready) return

                val remapped = FloatArray(9)
                @Suppress("DEPRECATION")
                val displayRot = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    display?.rotation ?: Surface.ROTATION_0
                } else {
                    (getSystemService(Context.WINDOW_SERVICE) as? WindowManager)?.defaultDisplay?.rotation
                        ?: Surface.ROTATION_0
                }
                when (displayRot) {
                    Surface.ROTATION_90 -> SensorManager.remapCoordinateSystem(
                        rotationMatrix, SensorManager.AXIS_Y, SensorManager.AXIS_MINUS_X, remapped
                    )
                    Surface.ROTATION_180 -> SensorManager.remapCoordinateSystem(
                        rotationMatrix, SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y, remapped
                    )
                    Surface.ROTATION_270 -> SensorManager.remapCoordinateSystem(
                        rotationMatrix, SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_X, remapped
                    )
                    else -> System.arraycopy(rotationMatrix, 0, remapped, 0, 9)
                }

                val orientation = FloatArray(3)
                SensorManager.getOrientation(remapped, orientation)
                val azimuthDeg = ((Math.toDegrees(orientation[0].toDouble()) + 360.0) % 360.0)
                compassSink?.success(
                    mapOf(
                        "heading" to azimuthDeg,
                        "accuracy" to lastAccuracy
                    )
                )
            }
        }

        compassListener = listener
        if (rotationVector != null) {
            sensorManager.registerListener(listener, rotationVector, SensorManager.SENSOR_DELAY_UI)
        } else {
            if (accel != null) sensorManager.registerListener(listener, accel, SensorManager.SENSOR_DELAY_UI)
            if (magnet != null) sensorManager.registerListener(listener, magnet, SensorManager.SENSOR_DELAY_UI)
        }
    }

    private fun stopCompassSensor() {
        val sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        compassListener?.let { sensorManager.unregisterListener(it) }
        compassListener = null
    }

    override fun onDestroy() {
        stopCompassSensor()
        compassSink = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            audioDeviceCallback?.let { audioManager?.unregisterAudioDeviceCallback(it) }
            audioDeviceCallback = null
        }
        tts?.stop()
        tts?.shutdown()
        super.onDestroy()
    }
}
