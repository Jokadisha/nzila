package cd.nzila.nzila

import android.content.Context
import android.print.PrintAttributes
import android.print.PrintManager
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val pages = mutableMapOf<String, WebView>()

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        // Isoler le transport du POS sans toucher au canal d’impression.
        TerminalTransport(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "cd.nzila.agent/print")
            .setMethodCallHandler { call, reply ->
                try {
                    val manager = getSystemService(Context.PRINT_SERVICE) as PrintManager
                    when (call.method) {
                        "status" -> {
                            val id = call.arguments as String
                            val job = manager.printJobs.firstOrNull { it.id.toString() == id }
                            val state = when {
                                job == null -> "unknown"
                                job.isCompleted -> "completed"
                                job.isFailed -> "failed"
                                job.isCancelled -> "cancelled"
                                job.isBlocked -> "blocked"
                                else -> "pending"
                            }
                            if (state != "pending" && state != "blocked") pages.remove(id)?.destroy()
                            reply.success(state)
                        }
                        "print" -> {
                            val reference = requireNotNull(call.argument<String>("reference"))
                            val body = requireNotNull(call.argument<String>("body"))
                            val title = if (call.argument<Boolean>("copy") == true) "DUPLICATA · $reference" else reference
                            // Construire le reçu avant de créer la WebView pour éviter une fuite en cas de données invalides.
                            val html = ticketHtml(reference, body, call.argument<Boolean>("copy") == true)
                            val page = WebView(this)
                            page.webViewClient = object : WebViewClient() {
                                private var submitted = false
                                override fun onPageFinished(view: WebView, url: String) {
                                    if (submitted) return
                                    submitted = true
                                    try {
                                        val attributes = PrintAttributes.Builder()
                                            // Prévoir le rouleau de 58 mm et la place de plusieurs lignes de texte.
                                            .setMediaSize(PrintAttributes.MediaSize("ticket58", "Ticket 58 mm", 2283, 11000))
                                            // Préférer le noir et blanc du papier thermique.
                                            .setColorMode(PrintAttributes.COLOR_MODE_MONOCHROME)
                                            .setMinMargins(PrintAttributes.Margins.NO_MARGINS)
                                            .build()
                                        val job = manager.print(title, view.createPrintDocumentAdapter(title), attributes)
                                        val id = job.id.toString()
                                        pages[id] = view
                                        reply.success(id)
                                    } catch (e: RuntimeException) {
                                        view.destroy()
                                        reply.error("PRINT", e.localizedMessage, null)
                                    }
                                }
                            }
                            page.loadDataWithBaseURL(null, html, "text/html", "UTF-8", null)
                        }
                        else -> reply.notImplemented()
                    }
                } catch (e: Exception) { // Signaler aussi un ticket JSON invalide.
                    reply.error("PRINT", e.localizedMessage, null)
                }
            }
    }
}
