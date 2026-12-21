package cd.nzila.nzila // Partager le canal de l’application Agent.

import android.text.TextUtils // Neutraliser les champs avant insertion dans le HTML.
import org.json.JSONObject // Décoder uniquement la structure de ticket attendue.

// Créer un document monochrome pour le rouleau 58 mm.
internal fun ticketHtml(reference: String, body: String, copy: Boolean): String {
    // Décoder les valeurs figées par Laravel.
    val data = JSONObject(body)
    // Échapper tous les textes, y compris la saisie libre du lieu.
    fun safe(value: String): String = TextUtils.htmlEncode(value)
    // Centraliser les champs simples du reçu.
    fun field(key: String): String = safe(data.getString(key))
    // Lire la liste complète sans tronquer les libellés.
    val items = data.getJSONArray("lines")
    // Produire une ligne de détail par infraction.
    val rows = (0 until items.length()).joinToString("") { index ->
        // Associer le code, la description et le prix.
        val item = items.getJSONArray(index)
        // Bloquer l’interprétation de balises fournies par un client.
        "<tr><td><b>${safe(item.getString(0))}</b><br>${safe(item.getString(1))}</td><td>${safe(item.getString(2))}</td></tr>"
    }
    // N’accepter que le motif binaire du code-barres.
    val pattern = data.getString("bars")
    // Borner la taille du dessin avant rendu.
    require(pattern.matches(Regex("[01]{1,400}")))
    // Préserver la largeur des modules et leurs zones blanches en SVG.
    val rects = pattern.indices.filter { pattern[it] == '1' }.joinToString("") { x ->
        // Tracer un module noir sur toute la hauteur du code.
        "<rect x='$x' y='0' width='1' height='40'/>"
    }
    // Signaler clairement une reproduction du même avis.
    val duplicate = if (copy) "<strong>DUPLICATA</strong>" else ""
    // Éviter toute dépendance réseau du service d’impression.
    return """
        <!doctype html><html lang="fr"><head><meta charset="utf-8">
        <!-- Interdire toute ressource active dans le document. -->
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
        <style>
        /* Réserver 48 mm au contenu et centrer sur les rouleaux plus larges. */
        @page { margin:0 } body { width:48mm; margin:3mm auto; color:#000; font:8pt/1.28 sans-serif; overflow-wrap:anywhere }
        /* Distinguer le titre, le numéro manuel et le statut de test. */
        header,footer { text-align:center } h1 { font-size:15pt; letter-spacing:1mm; margin:0 } strong { display:block; font-size:10pt }
        /* Reprendre les séparations pointillées de la référence. */
        hr { border:0; border-top:1px dashed #000; margin:2mm 0 }
        /* Garder les montants alignés même avec plusieurs lignes de libellé. */
        table { width:100%; border-collapse:collapse } td,th { text-align:left; padding:1mm 0; vertical-align:top }
        /* Préserver les groupes de chiffres. */
        td:last-child,th:last-child { text-align:right; white-space:nowrap; padding-left:1mm }
        /* Éviter de couper un prix ou le code-barres entre deux pages. */
        tr,footer { break-inside:avoid } svg { width:48mm; height:11mm; display:block } small { font-size:7pt }
        </style></head><body>
        <!-- Identifier le ticket sans reproduire de marque officielle. -->
        <header><h1>NZILA</h1><b>AVIS DE CONTRAVENTION</b>$duplicate<br>TEST • SANS VALEUR OFFICIELLE</header>
        <!-- Associer chaque reçu à l’avis réellement enregistré. -->
        <hr>Kinshasa · ${field("date")}<br>Agent · ${field("agent")}<br>Permis · ${field("license")}<br>Plaque · ${field("plate")}<br>Lieu · ${field("location")}
        <!-- Détail et total historiques de PostgreSQL. -->
        <hr><table><thead><tr><th>Infraction</th><th>Montant</th></tr></thead><tbody>$rows</tbody></table>
        <!-- Garder l’identifiant optique et sa transcription ensemble. -->
        <footer><hr><strong>TOTAL · ${field("total")}</strong><hr>Ne vaut pas reçu de paiement.<br><small>${safe(reference)}</small>
        <!-- Reproduire exactement les modules de E-08. -->
        <svg viewBox="0 0 ${pattern.length} 40" preserveAspectRatio="none" shape-rendering="crispEdges">$rects</svg>
        <!-- Fournir la lecture manuelle du numéro. -->
        <b>${field("serial")}</b></footer></body></html>
    """.trimIndent()
}
