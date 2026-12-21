// Contrôler les permissions sans navigateur.
import test from "node:test";
// Exiger l’égalité stricte.
import assert from "node:assert/strict";
// Tester le modèle utilisé par React.
import { allowed, claim, display } from "./model.js";
// Vérifier le refus par défaut.
test("Les profils mobiles et inconnus restent exclus", () => {
    // Inclure un droit pourtant connu.
    for (const role of ["agent", "citizen", "inconnu"])
        assert.deepEqual(allowed({ role, rights: ["fines"] }), []);
});
// Vérifier la séparation des tâches.
test("Instruction sans décision", () => {
    // Reproduire les droits du lecteur.
    assert.equal(
        claim({ role: "decision", rights: ["appeals"] }, "appeals", {}),
        false,
    );
    // Reproduire les droits de l’instructeur.
    const p = { role: "reviewer", rights: ["appeals", "claim_appeal"] };
    // Autoriser une seule prise en charge.
    assert.ok(claim(p, "appeals", {}));
    // Refuser la reprise.
    assert.equal(claim(p, "appeals", { in_review: true }), false);
    // Exclure les signalements.
    assert.equal(claim(p, "complaints", {}), false);
});
// Conserver la distinction entre intention et paiement.
test("Aucun règlement implicite", () =>
    assert.equal(display("confirmed_at", null), "En attente"));
