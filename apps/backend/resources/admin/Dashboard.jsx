// Construire les indicateurs à partir de la synthèse de l’unité.
import React from "react";
// Afficher les derniers avis uniquement si permis.
import Register from "./Register";
// Formater les montants en francs congolais.
import { money, sections } from "./model";
// Tracer les volumes en SVG sans bibliothèque graphique.
function Activity({ days }) {
    // Employer une échelle commune aux deux séries.
    const max = Math.max(1, ...days.flatMap((d) => [d.issued, d.paid]));
    // Montrer aussi les zéros sans inventer de barres.
    return (
        <article>
            <h3>Activité des sept derniers jours</h3>
            <svg
                viewBox="0 0 560 190"
                role="img"
                aria-label="Volumes journaliers de l’unité"
            >
                {/* Dessiner les repères horizontaux. */}
                {[0, 1, 2, 3, 4].map((n) => (
                    <path
                        key={n}
                        d={"M0 " + (152 - n * 32) + "h560"}
                        stroke="#e4ebf3"
                    />
                ))}
                {/* Rendre chaque nombre visible au-dessus de sa barre. */}
                {days.map((d, i) => (
                    <g
                        key={d.date}
                        transform={"translate(" + (40 + i * 80) + " 152)"}
                    >
                        {[d.issued, d.paid].map((v, j) => (
                            <g
                                key={j}
                                transform={"translate(" + (j * 28 - 14) + " 0)"}
                            >
                                <rect
                                    x="-10"
                                    y={(-124 * v) / max}
                                    width="20"
                                    height={(124 * v) / max}
                                    rx="3"
                                    fill={j ? "#159b87" : "#235ca5"}
                                />
                                <text y={(-124 * v) / max - 6}>{v}</text>
                            </g>
                        ))}
                        <text y="23">
                            {d.date.slice(8)}/{d.date.slice(5, 7)}
                        </text>
                    </g>
                ))}
            </svg>
            {/* Expliciter la portée des paiements. */}
            <small>🔵 Avis émis　 🟢 Paiements de test confirmés</small>
        </article>
    );
}
// Adapter le tableau de bord aux lectures du rôle.
export default function Dashboard({ data, rights, go, ...props }) {
    // Lire le résumé uniquement lorsqu’il est disponible.
    const s = data.summary;
    // Définir les indicateurs sans accéder à des dossiers supplémentaires.
    const cards = s
        ? [
              ["Avis émis", s.count],
              ["Montant émis", money(s.issued)],
              ["Paiements de test", money(s.simulated_paid)],
              ["À recouvrer", money(s.remaining)],
          ]
        : [];
    // Organiser la synthèse et les raccourcis autorisés.
    return (
        <>
            {s && (
                <section className="cards">
                    {cards.map(([label, value]) => (
                        <article key={label}>
                            <small>{label}</small>
                            <strong>{value}</strong>
                        </article>
                    ))}
                </section>
            )}
            {/* Ne pas afficher de compteur fictif pour les tâches non exposées. */}
            <section className={s ? "split" : ""}>
                {s && <Activity days={s.activity} />}
                <article>
                    <h3>Mes espaces</h3>
                    {rights.map((k) => (
                        <button className="link" key={k} onClick={() => go(k)}>
                            {sections[k][0]}
                            <span>
                                {data[k]?.total ?? data[k]?.items?.length}　→
                            </span>
                        </button>
                    ))}
                    {!rights.length && (
                        <p>
                            Votre profil donne uniquement accès à la synthèse de
                            l’unité.
                        </p>
                    )}
                </article>
            </section>
            {/* Donner un aperçu du premier registre disponible. */}
            {rights.length > 0 && (
                <Register
                    {...props}
                    kind={rights[0]}
                    data={data[rights[0]]}
                    go={rights[0] === "fines" ? go : null}
                    page={1}
                    change={(n) => go(rights[0], n)}
                />
            )}
        </>
    );
}
