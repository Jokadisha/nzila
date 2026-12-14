package cd.nzila.citizen

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "cd.nzila.citizen/evidence")
            .setMethodCallHandler { call, result ->
                if (call.method != "select") return@setMethodCallHandler result.notImplemented()
                if (pending != null) return@setMethodCallHandler result.error("busy", null, null)
                pending = result
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                    putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/jpeg", "image/png", "application/pdf"))
                }
                try {
                    startActivityForResult(intent, 804)
                } catch (e: RuntimeException) {
                    pending = null
                    result.error("unavailable", null, null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 804) return
        val reply = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) return reply.success(null)
        Thread {
            val bytes = runCatching {
                require(contentResolver.getType(uri) in listOf("image/jpeg", "image/png", "application/pdf"))
                contentResolver.openInputStream(uri)?.use { stream ->
                    val output = java.io.ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    while (true) {
                        val count = stream.read(buffer)
                        if (count < 0) break
                        require(output.size() + count <= 5_000_000)
                        output.write(buffer, 0, count)
                    }
                    require(output.size() > 0)
                    output.toByteArray()
                }
            }.getOrNull()
            runOnUiThread {
                if (bytes == null) reply.error("invalid", null, null) else reply.success(bytes)
            }
        }.start()
    }
}
