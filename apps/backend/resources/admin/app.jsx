// Monter l’application dans la vue Laravel.
import React, { useEffect, useState } from "react";
// Utiliser le moteur de rendu React du navigateur.
import { createRoot } from "react-dom/client";
// Donner un repère visuel à chaque rubrique.
import {
    LayoutDashboard,
    Receipt,
    Wallet,
    Scale,
    Flag,
    Book,
    Users,
    History,
    Activity,
    LogOut,
    RefreshCw,
    Printer,
} from "lucide-react";
// Séparer les parcours de connexion et de consultation.
import Login from "./Login";
// Charger la synthèse des opérations.
import Dashboard from "./Dashboard";
// Réutiliser le registre pour les pages détaillées.
import Register from "./Register";
// Administrer les téléphones sur le seul portail privé.
import Terminals from "./Terminals";
// Appliquer les permissions du serveur.
import { roles, allowed, sections, request, message } from "./model";
// Compiler les styles séparément.
import "./style.css";
// Répertorier les entrées de navigation.
const icons = {
    home: LayoutDashboard,
    fines: Receipt,
    payments: Wallet,
    appeals: Scale,
    complaints: Flag,
    catalog: Book,
    members: Users,
    // Identifier les appareils terrain.
    terminals: Printer,
    audit: History,
    health: Activity,
};
// Limiter la durée des données visibles à la session.
function Portal({ profile, exit }) {
    // Réinitialiser la pagination à chaque changement de rubrique.
    const [view, set] = useState("home"),
        [page, change] = useState(1),
        [version, reload] = useState(0);
    // Distinguer attente, succès et erreur.
    const [data, save] = useState(null),
        [error, warn] = useState("");
    // Calculer les rubriques à partir du profil authentifié.
    const rights = allowed(profile),
        summary = profile.rights.includes("summary");
    // Purger la vue précédente avant navigation.
    function go(k, n = 1) {
        save(null);
        warn("");
        set(k);
        change(n);
        reload((v) => v + 1);
    }
    // Revalider le jeton sur chaque requête.
    async function call(...args) {
        // Intercaler le jeton sans le placer dans le stockage du navigateur.
        try {
            return await request(args[0], profile.token, ...args.slice(1));
        } catch (e) {
            // Fermer l’interface si le rôle est retiré.
            if (["401", "403"].includes(e.message)) exit(message(e));
            throw e;
        }
    }
    // Charger seulement les ressources autorisées visibles.
    useEffect(() => {
        // Ignorer les réponses tardives après navigation.
        let current = true;
        // Demander la synthèse et le premier registre sur l’accueil.
        const keys =
            view === "home"
                ? [...(summary ? ["summary"] : []), ...rights.slice(0, 1)]
                : [view];
        // Charger les projections en parallèle.
        Promise.all(
            keys.map(async (k) => [
                k,
                await call(
                    (k === "catalog" ? "offenses" : k) + "?page=" + page,
                ),
            ]),
        )
            // Conserver la correspondance entre permission et données.
            .then((entries) => {
                if (current) save(Object.fromEntries(entries));
            })
            // Afficher un état récupérable.
            .catch((e) => {
                if (current) warn(message(e));
            });
        // Abandonner les anciennes vues.
        return () => {
            current = false;
        };
    }, [version, view, page]);
    // Fermer l’interface à l’expiration maximale de Sanctum.
    useEffect(() => {
        const id = setTimeout(() => exit("Session expirée."), 30 * 60 * 1000);
        return () => clearTimeout(id);
    }, []);
    // Décrire les actions communes.
    const props = { profile, call, go, rights, refresh: () => go(view, page) };
    // Conserver le titre dans le fil d’Ariane.
    const title = view === "home" ? "Tableau de bord" : sections[view][0];
    // Regrouper la navigation selon la maquette.
    const groups = {
        Pilotage: ["home", "fines", "payments", "appeals", "complaints"],
        Registres: ["catalog"],
        Système: ["members", "terminals", "audit", "health"],
    };
    // Afficher le périmètre et les contrôles globaux.
    return (
        <div className="shell">
            <aside>
                <b className="brand">NZILA</b>
                <small>ADMINISTRATION</small>
                {/* Omettre les groupes sans droit. */}
                {Object.entries(groups).map(([name, keys]) => {
                    const list = keys.filter(
                        (k) => k === "home" || rights.includes(k),
                    );
                    return (
                        list.length > 0 && (
                            <nav key={name}>
                                <small>{name}</small>
                                {list.map((k) => {
                                    const Icon = icons[k];
                                    return (
                                        <button
                                            key={k}
                                            aria-current={
                                                k === view ? "page" : undefined
                                            }
                                            onClick={() => go(k)}
                                        >
                                            <Icon size={18} />
                                            {k === "home"
                                                ? "Tableau de bord"
                                                : sections[k][0]}
                                        </button>
                                    );
                                })}
                            </nav>
                        )
                    );
                })}
                {/* Révoquer le jeton côté serveur. */}
                <button
                    onClick={async () => {
                        try {
                            await request("session", profile.token, "DELETE");
                            exit("");
                        } catch {
                            exit(
                                "Session locale fermée. Révocation distante non confirmée.",
                            );
                        }
                    }}
                >
                    <LogOut size={18} />
                    Se déconnecter
                </button>
            </aside>
            {/* Identifier l’unité réelle de la session. */}
            <main>
                <header className="top">
                    <span>Kinshasa　 /　 {title}</span>
                    <b>
                        {roles[profile.role]} · {profile.unit.code}
                    </b>
                </header>
                <div className="body">
                    <header>
                        <div>
                            <h1>{title}</h1>
                            <small>
                                {profile.unit.organization} ·{" "}
                                {profile.unit.territory} · Test
                            </small>
                        </div>
                        {/* Limiter l’impression du rapport aux données déjà accessibles. */}
                        <div className="actions">
                            {summary && view === "home" && data && (
                                <button onClick={() => window.print()}>
                                    <Printer size={17} />
                                    Imprimer
                                </button>
                            )}
                            <button className="primary" onClick={props.refresh}>
                                <RefreshCw size={16} />
                                Actualiser
                            </button>
                        </div>
                    </header>
                    {/* Réinitialiser chaque filtre et fiche à la navigation. */}
                    {error ? (
                        <p role="alert">{error}</p>
                    ) : !data ? (
                        <p role="status">Chargement…</p>
                    ) : view === "home" ? (
                        <Dashboard {...props} data={data} />
                    ) : view === "terminals" ? (
                        <Terminals {...props} data={data.terminals} page={page} />
                    ) : (
                        <Register
                            {...props}
                            go={null}
                            kind={view}
                            data={data[view]}
                            page={page}
                            change={(n) => go(view, n)}
                        />
                    )}
                </div>
            </main>
        </div>
    );
}
// Garder le jeton exclusivement en mémoire.
function App() {
    // Perdre les preuves lors du rechargement.
    const [profile, open] = useState(null),
        [notice, set] = useState("");
    // Démonter intégralement le portail à la sortie.
    return profile ? (
        <Portal
            profile={profile}
            exit={(msg) => {
                open(null);
                set(msg);
            }}
        />
    ) : (
        <Login open={open} notice={notice} />
    );
}
// Démarrer sur la connexion.
createRoot(document.getElementById("root")).render(<App />);
