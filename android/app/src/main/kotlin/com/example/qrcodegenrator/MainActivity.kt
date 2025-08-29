package com.example.qrcodegenrator

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.saveImage/gallery"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "saveImage") {
                val name = call.argument<String>("name") ?: "qr_code.png"
                val bytes = call.argument<ByteArray>("bytes")

                if (bytes != null) {
                    try {
                        val resolver = contentResolver
                        val contentValues = ContentValues().apply {
                            put(MediaStore.Images.Media.DISPLAY_NAME, name)
                            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES)
                                put(MediaStore.Images.Media.IS_PENDING, 1)
                            }
                        }

                        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, contentValues)
                        if (uri != null) {
                            val outputStream: OutputStream? = resolver.openOutputStream(uri)
                            outputStream?.use { stream ->
                                stream.write(bytes)
                                stream.flush()
                            }

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                contentValues.clear()
                                contentValues.put(MediaStore.Images.Media.IS_PENDING, 0)
                                resolver.update(uri, contentValues, null, null)
                            }

                            result.success(uri.toString())
                        } else {
                            result.error("SAVE_FAILED", "Could not insert image into MediaStore", null)
                        }
                    } catch (e: Exception) {
                        result.error("EXCEPTION", e.message, null)
                    }
                } else {
                    result.error("INVALID_ARGUMENT", "Image byte data is null", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
