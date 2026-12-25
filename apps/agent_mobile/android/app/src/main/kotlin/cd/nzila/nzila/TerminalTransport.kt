// Transport réservé à la variante Android de NZILA.
package cd.nzila.nzila

// Accéder au coffre privé de cette application.
import android.security.keystore.KeyGenParameterSpec
// Définir les usages de la clé.
import android.security.keystore.KeyProperties
// Revenir sur le fil Flutter après chaque requête.
import android.os.Handler
// Utiliser la boucle principale.
import android.os.Looper
// Brancher le canal sur le moteur existant.
import io.flutter.embedding.engine.FlutterEngine
// Recevoir les paramètres de requête.
import io.flutter.plugin.common.MethodCall
// Retourner des réponses structurées sans journaux.
import io.flutter.plugin.common.MethodChannel
// Limiter les requêtes à HTTPS.
import java.net.URL
// Créer une clé propre à cette installation.
import java.security.KeyPairGenerator
// Lire uniquement la référence opaque à la clé.
import java.security.KeyStore
// Fixer la courbe largement prise en charge sur Android.
import java.security.spec.ECGenParameterSpec
// Définir la durée du certificat local.
import java.util.Date
// Isoler le réseau du rendu.
import java.util.concurrent.Executors
// Valider le nom du serveur et sa chaîne publique par défaut.
import javax.net.ssl.HttpsURLConnection
// Construire un contexte TLS indépendant.
import javax.net.ssl.SSLContext

// Conserver une seule clé pour le cycle de vie du terminal.
class TerminalTransport(engine: FlutterEngine) {
    // Sérialiser la génération et les échanges pour éviter les courses.
    private companion object {
        // Distinguer cette clé des futures clés de production.
        const val ALIAS = "nzila.staging.v1"
        // Réutiliser le même fil à travers les recréations d’activité.
        val worker = Executors.newSingleThreadExecutor()
    }

    init {
        // N’accepter que la commande HTTP applicative.
        MethodChannel(engine.dartExecutor.binaryMessenger, "cd.nzila.agent/tls").setMethodCallHandler { call, result ->
            // Traiter les requêtes en dehors du fil graphique.
            worker.execute {
                // Ne jamais transmettre les exceptions contenant des données réseau.
                val response = runCatching { send(call) }
                // Renvoyer le résultat au moteur sur le fil principal.
                Handler(Looper.getMainLooper()).post {
                    // Distinguer le refus TLS des interruptions réseau.
                    response.fold({ result.success(it) }, {
                        // Ne publier aucun détail du certificat dans les traces.
                        result.error(if (it is javax.net.ssl.SSLException) "TLS" else "NETWORK", null, null)
                    })
                }
            }
        }
    }

    // Générer une preuve de possession sans exporter le secret.
    private fun context(): SSLContext {
        // Charger les entrées réservées à l’UID Android de NZILA.
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        // Renouveler uniquement à expiration ou au premier usage.
        val cert = store.getCertificate(ALIAS) as? java.security.cert.X509Certificate
        // Un renouvellement exige une nouvelle activation côté superviseur.
        if (cert == null || cert.notAfter.before(Date())) {
            // Refuser les appareils antérieurs à Android 6.
            check(android.os.Build.VERSION.SDK_INT >= 23)
            // Demander une clé de signature matérielle si disponible.
            val generator = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
            // Limiter les usages à la signature du défi et du certificat.
            val spec = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY)
                // Utiliser P-256 pour TLS.
                .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
                // Autoriser la signature SHA-256.
                .setDigests(KeyProperties.DIGEST_SHA256)
                // Ne pas inscrire l’identité de l’agent dans le certificat.
                .setCertificateSubject(javax.security.auth.x500.X500Principal("CN=NZILA Test"))
                // Limiter la durée de cette clé de démonstration à un an.
                .setCertificateNotAfter(Date(System.currentTimeMillis() + 365L * 86400000))
                // Valider la spécification.
                .build()
            // Configurer le fournisseur Android.
            generator.initialize(spec)
            // Conserver le secret à l’intérieur du coffre.
            generator.generateKeyPair()
        }
        // Restreindre le choix de certificat à l’alias du POS.
        val keys = object : javax.net.ssl.X509ExtendedKeyManager() {
            // Signaler la disponibilité de la clé elliptique.
            override fun getClientAliases(type: String?, issuers: Array<out java.security.Principal>?) = if (type == "EC") arrayOf(ALIAS) else null
            // Répondre aux connexions utilisant un socket.
            override fun chooseClientAlias(types: Array<out String>?, issuers: Array<out java.security.Principal>?, socket: java.net.Socket?) = ALIAS
            // Répondre également au moteur TLS de Conscrypt.
            override fun chooseEngineClientAlias(types: Array<out String>?, issuers: Array<out java.security.Principal>?, engine: javax.net.ssl.SSLEngine?) = ALIAS
            // Limiter la chaîne au terminal.
            override fun getCertificateChain(alias: String?) = if (alias == ALIAS) store.getCertificateChain(ALIAS).map { it as java.security.cert.X509Certificate }.toTypedArray() else null
            // Retourner une référence non exportable.
            override fun getPrivateKey(alias: String?) = if (alias == ALIAS) store.getKey(ALIAS, null) as java.security.PrivateKey else null
            // Ne jamais servir comme serveur TLS.
            override fun getServerAliases(type: String?, issuers: Array<out java.security.Principal>?) = null
            // Refuser le rôle serveur.
            override fun chooseServerAlias(type: String?, issuers: Array<out java.security.Principal>?, socket: java.net.Socket?) = null
        }
        // Conserver le magasin de confiance système pour le serveur.
        return SSLContext.getInstance("TLS").apply { init(arrayOf(keys), null, null) }
    }

    // Effectuer un seul échange sans redirection.
    private fun send(call: MethodCall): Map<String, Any> {
        // Vérifier la destination avant toute transmission.
        val url = URL(requireNotNull(call.argument<String>("url")))
        // Limiter le canal aux chemins applicatifs chiffrés.
        require(call.method == "send" && url.protocol == "https" && url.userInfo == null && url.path.startsWith("/api/v1/demo/"))
        // Créer une connexion HTTPS avec contrôle de nom standard.
        val connection = url.openConnection() as HttpsURLConnection
        try {
            // Présenter la preuve du terminal.
            connection.sslSocketFactory = context().socketFactory
            // Interdire les changements d’origine.
            connection.instanceFollowRedirects = false
            // Éviter toute copie dans le cache HTTP.
            connection.useCaches = false
            // Limiter les connexions lentes.
            connection.connectTimeout = 6000
            // Borner la lecture à quinze secondes.
            connection.readTimeout = 15000
            // Respecter la méthode du client.
            connection.requestMethod = requireNotNull(call.argument<String>("method"))
            // Envoyer les preuves dans les en-têtes.
            requireNotNull(call.argument<Map<String, String>>("headers")).forEach { (key, value) ->
                // Laisser l’implémentation HTTP contrôler les caractères interdits.
                connection.setRequestProperty(key, value)
            }
            // Transmettre le JSON uniquement en écriture.
            call.argument<String>("body")?.let {
                // Éviter toute réémission automatique du corps.
                val bytes = it.toByteArray(Charsets.UTF_8)
                // Annoncer le nombre exact d’octets.
                connection.setFixedLengthStreamingMode(bytes.size)
                // Activer le corps POST.
                connection.doOutput = true
                // Libérer le flux après envoi.
                connection.outputStream.use { out -> out.write(bytes) }
            }
            // Conserver les statuts de refus sans exposer leur contenu.
            val status = connection.responseCode
            // Lire uniquement le JSON utile.
            val text = if (status == 200) connection.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() } else ""
            // Déléguer le traitement métier au client Dart.
            return mapOf("status" to status, "text" to text)
        } finally {
            // Libérer les connexions même après échec.
            connection.disconnect()
        }
    }
}
