// Isoler les codes temporaires dans la mémoire de la page.
import React, { useEffect, useState } from "react";
// Afficher des messages de refus compréhensibles.
import { message } from "./model";
// Traduire les états enregistrés.
const labels = {pending:"En attente",active:"Actif",suspended:"Suspendu",revoked:"Révoqué"};
// Distinguer les actions réversibles.
const actions = {pair:"Générer un code",suspend:"Suspendre",resume:"Réactiver",revoke:"Révoquer"};
// Limiter la liste aux appareils de l’unité courante.
export default function Terminals({data, call, page, go}) {
    // Verrouiller les commandes concurrentes.
    const [busy, lock] = useState(false);
    // Effacer le secret à la fermeture de la rubrique.
    const [notice, show] = useState("");
    // Refléter les changements sans perdre le code d’activation.
    const [rows, update] = useState(data.items);
    // Supprimer le code au terme des dix minutes.
    useEffect(() => {
        // Ne rien planifier en l’absence de message.
        if (!notice) return;
        // Ne jamais conserver de code dans le navigateur après expiration.
        const timer = setTimeout(() => show(""), 600000);
        // Annuler l’ancien délai à chaque changement.
        return () => clearTimeout(timer);
    }, [notice]);
    // Demander une confirmation avant de fermer les sessions existantes.
    async function change(matricule, action) {
        // Mentionner l’appareil à modifier.
        if (!window.confirm(actions[action]+" pour "+matricule+" ? La session actuelle sera fermée. Un nouveau code remplace la liaison précédente.")) return;
        // Bloquer les doubles clics.
        lock(true);
        // Effacer le précédent code.
        show("");
        try {
            // Envoyer exclusivement le matricule et la transition autorisée.
            const result = await call("terminals","POST",{matricule,action});
            // Rafraîchir uniquement la ligne sélectionnée.
            update(rows.map(r => r.matricule === matricule ? {...r,state:result.state,deadline:null,expires_at:action==="pair"||action==="revoke"?null:r.expires_at} : r));
            // Identifier clairement le compte concerné.
            show(result.code ? matricule+" · Code valable 10 minutes : "+result.code : matricule+" · "+labels[result.state]);
        } catch (error) {
            // Ne jamais montrer la réponse brute.
            show(error.message==="409"?"État incompatible. Actualisez ou générez un nouveau code.":message(error));
        } finally {
            // Autoriser la suite des opérations.
            lock(false);
        }
    }
    // Afficher les données sans empreinte ou secret permanent.
    return <section>
        <p>Un téléphone par agent. Sur E-01, saisissez le code uniquement à la première connexion ou au renouvellement.</p>
        {notice && <article role="status"><strong>{notice}</strong> <button onClick={()=>show("")}>Masquer</button></article>}
        <table><thead><tr><th>Matricule</th><th>État</th><th>Échéance</th><th>Gestion du terminal</th></tr></thead>
        <tbody>{rows.map(r=>{
            // Distinguer les autorisations expirées.
            const end = r.deadline || r.expires_at;
            // Conserver une ligne par compte.
            return <tr key={r.matricule}>
                <td>{r.matricule}</td>
                <td>{end && Date.parse(end)<Date.now()?"Expiré":labels[r.state]||"À activer"}</td>
                <td>{end?new Date(end).toLocaleString("fr-FR"):"—"}</td>
                <td>{Object.keys(actions).filter(a=>a==="pair"||(a==="revoke"&&r.state&&r.state!=="revoked")||(a==="suspend"&&r.state==="active")||(a==="resume"&&r.state==="suspended")).map(a=>
                    <button className={a==="pair"?"primary":""} key={a} disabled={busy} onClick={()=>change(r.matricule,a)}>{actions[a]}</button>)}</td>
            </tr>;
        })}</tbody></table>
        {page>1 && <button onClick={()=>go("terminals",page-1)}>Précédent</button>}
        {page<data.last_page && <button onClick={()=>go("terminals",page+1)}>Suivant</button>}
    </section>;
}
