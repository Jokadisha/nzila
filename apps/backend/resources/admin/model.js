// Traduire les profils autorisés par Laravel.
export const roles = {
    super_admin: "Administrateur",
    technical: "Responsable technique",
    functional: "Gestionnaire du catalogue",
    director: "Direction",
    supervisor: "Superviseur",
    finance: "Finances",
    reviewer: "Instructeur",
    decision: "Décision · lecture",
    inspector: "Inspecteur",
    auditor: "Auditeur",
    support: "Assistance",
};
// Associer chaque vue à sa permission et aux champs consultables.
export const sections = {
    // Conserver le numéro et les montants enregistrés.
    fines: [
        "Contraventions",
        "ticket_no",
        "plate",
        "total",
        "created_at",
        "confirmed_at",
    ],
    // Ne proposer aucune confirmation bancaire.
    payments: ["Paiements", "id", "fine_id", "amount", "confirmed_at"],
    // Garder les deux circuits d’instruction séparés.
    appeals: ["Contestations", "id", "fine_id", "created_at", "in_review"],
    // Les motifs sont disponibles uniquement dans la fiche autorisée.
    complaints: ["Signalements", "id", "fine_id", "created_at", "in_review"],
    // Afficher le barème de l’unité.
    catalog: ["Infractions", "code", "label", "amount"],
    // Ne jamais exposer de mot de passe ou de secret POS.
    members: ["Accès et rôles", "user_id", "role", "active"],
    // Réserver la gestion du POS aux superviseurs de l’unité.
    terminals: ["Terminaux POS", "matricule", "state"],
    // Lire les événements horodatés.
    audit: ["Journal d’audit", "event", "actor_id", "created_at", "reference"],
    // Réserver la disponibilité aux profils techniques.
    health: ["État des services", "ready"],
};
// Conserver le refus par défaut, y compris pour les comptes mobiles.
export const allowed = (p) =>
    Object.hasOwn(roles, p.role)
        ? Object.keys(sections).filter((k) => p.rights.includes(k))
        : [];
// Ne jamais permettre la décision ou la clôture.
export const claim = (p, k, row) =>
    !row.in_review &&
    allowed(p).includes(k) &&
    { appeals: "claim_appeal", complaints: "claim_complaint" }[k] !==
        undefined &&
    p.rights.includes(k === "appeals" ? "claim_appeal" : "claim_complaint");
// Formater uniquement les montants entiers retournés par Laravel.
export const money = (n) => Number(n).toLocaleString("fr-FR") + " CDF";
// Traduire les intitulés dans les tableaux et les fiches.
export const labels = {
    id: "Référence",
    ticket_no: "Avis",
    fine_id: "Contravention",
    plate: "Plaque",
    license: "Permis",
    total: "Total",
    amount: "Montant",
    created_at: "Date",
    confirmed_at: "Paiement",
    in_review: "Instruction",
    reason: "Motif",
    code: "Code",
    label: "Infraction",
    user_id: "Compte",
    role: "Profil",
    active: "Accès",
    event: "Événement",
    actor_id: "Auteur",
    reference: "Référence",
    ready: "Services",
};
// Préserver les valeurs sources pour les recherches.
export function display(key, v) {
    // Distinguer une intention et un règlement simulé.
    if (key === "confirmed_at") return v ? "Confirmé · test" : "En attente";
    // Traduire les indicateurs sans transformer un statut en action.
    if (key === "in_review") return v ? "En cours" : "À instruire";
    // Identifier une affectation révoquée.
    if (key === "active") return v ? "Actif" : "Suspendu";
    // Rendre visible une indisponibilité.
    if (key === "ready") return v ? "Opérationnels" : "Indisponibles";
    // Éviter les valeurs techniques nulles.
    if (v == null) return "—";
    // Unifier les devises.
    if (["amount", "total"].includes(key)) return money(v);
    // Traduire aussi les affectations mobiles.
    if (key === "role")
        return roles[v] || { agent: "Agent", citizen: "Usager" }[v] || v;
    // Harmoniser les numéros de tickets.
    if (key === "ticket_no") return "N° " + String(v).padStart(8, "0");
    // Convertir les dates du serveur dans le fuseau de Kinshasa.
    if (key === "created_at")
        return new Date(v).toLocaleString("fr-FR", {
            timeZone: "Africa/Kinshasa",
            dateStyle: "short",
            timeStyle: "short",
        });
    // Laisser React échapper les chaînes.
    return String(v);
}
// Limiter les échanges au serveur de la vue.
export async function request(path, token, method = "GET", body, key) {
    // Envoyer les preuves uniquement en en-têtes et en mémoire.
    const headers = {
        Accept: "application/json",
        "Content-Type": "application/json",
    };
    // Utiliser le jeton Sanctum après authentification.
    if (token) headers.Authorization = "Bearer " + token;
    // Conserver la même clé après une erreur de transport.
    if (key) headers["Idempotency-Key"] = key;
    // Interdire redirections et mise en cache.
    const res = await fetch("/api/v1/demo/exercise/" + path, {
        method,
        headers,
        body: JSON.stringify(body),
        cache: "no-store",
        credentials: "omit",
        redirect: "error",
        signal: AbortSignal.timeout(15000),
    });
    // Remonter uniquement le statut public.
    if (!res.ok) throw new Error(String(res.status));
    // Exiger une réponse du serveur de test.
    const payload = await res.json();
    // Refuser les enveloppes externes.
    if (payload.demo !== true || !payload.data) throw new Error("502");
    // Ne renvoyer que les champs métier.
    return payload.data;
}
// Expliquer les erreurs récupérables sans divulguer le serveur.
export const message = (e) =>
    ({
        401: "Connexion refusée ou session expirée. Demandez un nouveau code.",
        403: "Accès refusé pour ce profil.",
        409: "Dossier déjà pris en charge. Actualisez la liste.",
        422: "Vérifiez les valeurs saisies.",
        429: "Trop de tentatives. Patientez une minute.",
    })[e.message] || "Service indisponible. Réessayez.";
