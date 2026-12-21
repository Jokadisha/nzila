// Gérer les sélections et l’état des fiches.
import React, { useState, useRef, useEffect } from "react";
// Identifier la fiche et son bouton de fermeture.
import { ChevronRight, X } from "lucide-react";
// Réutiliser le contrat de présentation.
import { sections, claim, display, labels, message } from "./model";
// Ouvrir un dialogue natif avec focus captif.
function Detail({ kind, row, profile, call, close, refresh }) {
    // Garder la même clé pour chaque tentative sur cette fiche.
    const [key] = useState(() => crypto.randomUUID()),
        [busy, wait] = useState(false),
        [error, warn] = useState("");
    // Présenter le dialogue à son montage.
    const dialog = useRef(null);
    // Gérer le clavier via la boîte de dialogue HTML.
    useEffect(() => {
        dialog.current.showModal();
    }, []);
    // Prendre un dossier sans décision ni clôture.
    async function assign() {
        // Bloquer les clics répétés.
        wait(true);
        // Vérifier le retour de la transaction.
        try {
            // L’API détermine l’instructeur par son jeton.
            await call(kind + "/" + row.id + "/assignments", "POST", {}, key);
            // Relire la liste après confirmation.
            refresh();
        } catch (e) {
            warn(message(e));
            wait(false);
        }
    }
    // Ne présenter que les champs explicitement traduits.
    return (
        <dialog
            ref={dialog}
            onCancel={(e) => (busy ? e.preventDefault() : close())}
        >
            <header>
                <h2>{sections[kind][0]}</h2>
                <button disabled={busy} aria-label="Fermer" onClick={close}>
                    <X />
                </button>
            </header>
            {/* Présenter les références complètes dans la fiche. */}
            <dl>
                {Object.entries(row)
                    .filter(([k]) => Object.hasOwn(labels, k))
                    .map(([k, v]) => (
                        <div key={k}>
                            <dt>{labels[k]}</dt>
                            <dd>{display(k, v)}</dd>
                        </div>
                    ))}
            </dl>
            {/* Reprendre les prix historiques. */}
            {row.items?.map((item) => (
                <p key={item.code}>
                    {item.code} · {item.label} —{" "}
                    {display("amount", item.amount)}
                </p>
            ))}
            {/* Seuls les instructeurs voient ce bouton. */}
            {claim(profile, kind, row) && (
                <button className="primary" disabled={busy} onClick={assign}>
                    Confirmer la prise en instruction
                </button>
            )}
            {error && <p role="alert">{error}</p>}
        </dialog>
    );
}
// Réutiliser la liste pour les projections paginées et les derniers avis.
export default function Register({
    kind,
    data,
    profile,
    call,
    refresh,
    page,
    change,
    go,
}) {
    // Filtrer uniquement la page réellement chargée.
    const [term, filter] = useState(""),
        [selected, select] = useState(null);
    // Retenir l’ordre des colonnes du registre.
    const [title, ...keys] = sections[kind];
    // Afficher également la sonde non paginée.
    const rows = data.items ?? [data];
    // Filtrer par référence ou valeur présentée.
    const visible = go
        ? rows.slice(0, 4)
        : rows.filter((row) =>
              [row.id, ...keys.map((k) => display(k, row[k]))]
                  .join(" ")
                  .toLowerCase()
                  .includes(term.trim().toLowerCase()),
          );
    // Utiliser un tableau défilant sur mobile.
    return (
        <article>
            <header>
                <h3>{go ? "Dernières contraventions" : title}</h3>
                {go ? (
                    <button onClick={() => go("fines")}>Tout afficher →</button>
                ) : (
                    <input
                        placeholder="Rechercher sur cette page"
                        aria-label="Rechercher sur cette page"
                        value={term}
                        onChange={(e) => filter(e.target.value)}
                    />
                )}
            </header>
            {/* Conserver la fiche accessible au clavier. */}
            <div className="scroll">
                <table>
                    <thead>
                        <tr>
                            {keys.map((k) => (
                                <th key={k}>{labels[k]}</th>
                            ))}
                            <th>Fiche</th>
                        </tr>
                    </thead>
                    {/* Afficher les valeurs complètes au survol. */}
                    <tbody>
                        {visible.map((row, i) => (
                            <tr key={i} onClick={() => select(row)}>
                                {keys.map((k) => (
                                    <td key={k} title={display(k, row[k])}>
                                        <span
                                            className={
                                                [
                                                    "confirmed_at",
                                                    "active",
                                                    "in_review",
                                                    "ready",
                                                ].includes(k)
                                                    ? row[k]
                                                        ? "green"
                                                        : "amber"
                                                    : ""
                                            }
                                        >
                                            {display(k, row[k])}
                                        </span>
                                    </td>
                                ))}
                                <td>
                                    <button
                                        aria-label={
                                            "Ouvrir la fiche " + (i + 1)
                                        }
                                    >
                                        <ChevronRight size={17} />
                                    </button>
                                </td>
                            </tr>
                        ))}
                    </tbody>
                </table>
            </div>
            {/* Distinguer une absence de résultat d’une erreur réseau. */}
            {!visible.length && <p>Aucun résultat dans cette sélection.</p>}
            {/* Rester dans les limites de pagination serveur. */}
            {!go && data.last_page > 1 && (
                <footer>
                    <button
                        disabled={page === 1}
                        onClick={() => change(page - 1)}
                    >
                        Précédent
                    </button>
                    {page} / {data.last_page}
                    <button
                        disabled={page >= data.last_page}
                        onClick={() => change(page + 1)}
                    >
                        Suivant
                    </button>
                </footer>
            )}
            {/* Retirer la fiche une fois fermée. */}
            {selected && (
                <Detail
                    {...{ kind, profile, call, refresh }}
                    row={selected}
                    close={() => select(null)}
                />
            )}
        </article>
    );
}
