// Conserver les secrets seulement pendant la saisie.
import React, { useState } from "react";
// Identifier la protection de la session.
import { ShieldCheck } from "lucide-react";
// Vérifier le rôle à partir du serveur.
import { request, roles, message } from "./model";
// Reprendre les deux étapes de la maquette avec une seule vérification serveur.
export default function Login({ open, notice }) {
    // Gérer le passage à la console distincte.
    const [credentials, set] = useState(null),
        [error, warn] = useState(notice),
        [busy, wait] = useState(false);
    // Contrôler les deux formulaires sans soumission HTML.
    async function submit(e) {
        // Garder les secrets hors de l’URL.
        e.preventDefault();
        // Lire la seule étape visible.
        const fields = Object.fromEntries(new FormData(e.currentTarget));
        // Effacer l’erreur précédente.
        warn("");
        // Attendre le code avant toute requête.
        if (!credentials) return set(fields);
        // Empêcher les doubles connexions.
        wait(true);
        // Révoquer également une ouverture interrompue.
        let token;
        // Vérifier le profil et ses droits.
        try {
            // Soumettre les deux facteurs ensemble.
            token = (
                await request("session", null, "POST", {
                    ...credentials,
                    ...fields,
                })
            ).token;
            // Lire le territoire depuis le serveur.
            const p = await request("profile", token);
            // Écarter les identités mobiles.
            if (!Object.hasOwn(roles, p.role)) throw new Error("403");
            // Remettre la session à la racine.
            open({ ...p, token });
        } catch (e) {
            // Fermer tout jeton refusé.
            if (token)
                await request("session", token, "DELETE").catch(() => {});
            // Présenter un motif sans donnée sensible.
            warn(message(e));
        } finally {
            wait(false);
        }
    }
    // Afficher une carte d’identification responsive.
    return (
        <main className="login">
            <section>
                <b className="brand">NZILA</b>
                <h1>Administration</h1>
                <p>Contraventions routières · Kinshasa</p>
            </section>
            {/* Séparer visuellement l’étape de connexion et le code. */}
            <form key={!!credentials} onSubmit={submit}>
                <ShieldCheck size={36} />
                <small>ACCÈS SÉCURISÉ · ÉTAPE {credentials ? 2 : 1} / 2</small>
                <h2>{credentials ? "Double authentification" : "Connexion"}</h2>
                {/* Utiliser la console de recette comme second canal. */}
                {credentials ? (
                    <>
                        <p>
                            Saisissez le code de la console locale. Il expire
                            après trois minutes.
                        </p>
                        <label>
                            Code à huit chiffres
                            <input
                                required
                                name="otp"
                                inputMode="numeric"
                                pattern="[0-9]{8}"
                                maxLength={8}
                                autoComplete="one-time-code"
                            />
                        </label>
                    </>
                ) : (
                    <>
                        <label>
                            Adresse électronique
                            <input
                                type="email"
                                required
                                name="email"
                                autoComplete="username"
                            />
                        </label>
                        <label>
                            Mot de passe
                            <input
                                type="password"
                                required
                                name="password"
                                autoComplete="current-password"
                            />
                        </label>
                    </>
                )}
                {/* Préserver les erreurs accessibles. */}
                {error && <p role="alert">{error}</p>}
                <button className="primary" disabled={busy}>
                    {busy
                        ? "Vérification…"
                        : credentials
                          ? "Se connecter"
                          : "Continuer"}
                </button>
                {/* Autoriser la correction du compte. */}
                {credentials && (
                    <button
                        type="button"
                        disabled={busy}
                        onClick={() => {
                            set(null);
                            warn("");
                        }}
                    >
                        Retour
                    </button>
                )}
                <small>Environnement de test · Accès réservé</small>
            </form>
        </main>
    );
}
