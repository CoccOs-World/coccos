#!/usr/bin/env python3
"""Exporte l'arbre des dossiers de pictOthèque (coccos.org) vers CoccOs V2.

Ce qui est rangé dans Odoo se retrouve à l'identique dans l'explorateur de CoccOs : mêmes
dossiers, mêmes parents, même ordre, même couverture, mêmes noms dans les trois langues.

Écrit (dans classeur/bibliotheque/) :
  arbre.csv               tag ; parent ; ordre ; couverture ; fr ; en ; es ; tag_en ; tag_es
                          parent vide = un dossier de la racine ; couverture vide = sa première vignette.
                          Lu par la V2 seule : la V1 garde categories.csv tel qu'il est.
  langues/categories.csv  tag ; fr ; en ; es ; tag_en ; tag_es (les noms, pour LanguesV2)

Et vérifie, sans rien écrire : chaque vignette de vignettes.csv porte bien, dans ses tags, les
dossiers où Odoo la range — un écart est listé, à corriger avant de livrer.

Usage :  python3 outils/bibliotheque/exporter_arbre.py           (depuis la racine du dépôt CoccOs)
         python3 outils/bibliotheque/exporter_arbre.py --verifier (compare seulement, n'écrit rien)
Il faut l'alias ssh « coccos » (posé par Freddy) et le droit sudo -u odoo sur le serveur.
"""
import csv
import io
import json
import pathlib
import subprocess
import sys

DOSSIER = pathlib.Path(__file__).resolve().parents[2] / "classeur" / "bibliotheque"

SCRIPT_SHELL = r'''
import json
C = env["pictotheque.categorie"].search([("tag", "!=", ".")], order="sequence, name")
dossiers = []
for c in C:
    parent = c.parent_id
    dossiers.append({
        "tag": c.tag, "parent": "" if (not parent or parent.tag == ".") else parent.tag,
        "ordre": c.sequence, "couverture": c.couverture_id.code or "",
        "fr": c.name, "en": c.name_en or "", "es": c.name_es or "",
        "tag_en": c.tag_en or "", "tag_es": c.tag_es or "",
        "vignettes": sorted(c.vignette_ids.mapped("code")),
    })
print("JSON:" + json.dumps(dossiers))
'''


def lire_odoo():
    commande = ("cd /tmp && sudo -u odoo odoo shell -c /etc/odoo/odoo.conf -d coccos.org --no-http "
                "--log-level=error")
    sortie = subprocess.run(["ssh", "coccos", commande], input=SCRIPT_SHELL, capture_output=True,
                            text=True, timeout=300)
    for ligne in sortie.stdout.splitlines():
        if ligne.startswith("JSON:"):
            return json.loads(ligne[5:])
    sys.exit("Rien reçu de coccos.org :\n" + sortie.stderr[-2000:])


def ecrire(chemin, entete, lignes):
    tampon = io.StringIO()
    w = csv.writer(tampon, delimiter=";", lineterminator="\n")
    w.writerow(entete)
    w.writerows(lignes)
    chemin.write_text(tampon.getvalue(), encoding="utf-8")


def ecarts(dossiers):
    """Les vignettes rangées dans Odoo dont la ligne de vignettes.csv ne porte pas le tag."""
    tags = {}
    with open(DOSSIER / "vignettes.csv", encoding="utf-8") as f:
        for ligne in csv.DictReader(f, delimiter=";"):
            tags[ligne["id"].strip()] = {t.strip() for t in ligne["tags"].split(",") if t.strip()}
    problemes = []
    for d in dossiers:
        for code in d["vignettes"]:
            if code not in tags:
                problemes.append("%s : rangée dans « %s » sur coccos.org, absente de vignettes.csv" % (code, d["tag"]))
            elif d["tag"] not in tags[code]:
                problemes.append("%s : rangée dans « %s » sur coccos.org, tag absent de vignettes.csv" % (code, d["tag"]))
    for code, ses_tags in tags.items():
        for d in dossiers:
            if d["tag"] in ses_tags and code not in d["vignettes"]:
                problemes.append("%s : porte « %s » dans vignettes.csv, pas rangée là sur coccos.org" % (code, d["tag"]))
    return problemes


def main():
    verifier = "--verifier" in sys.argv
    dossiers = lire_odoo()
    connus = {d["tag"] for d in dossiers}
    for d in dossiers:
        if d["parent"] and d["parent"] not in connus:
            print("⚠ %s : parent « %s » inconnu" % (d["tag"], d["parent"]))
        if d["couverture"] and not (DOSSIER / "images" / (d["couverture"] + ".webp")).exists():
            print("⚠ %s : la couverture « %s » n'a pas d'image dans CoccOs" % (d["tag"], d["couverture"]))
    if not verifier:
        ecrire(DOSSIER / "arbre.csv", ["tag", "parent", "ordre", "couverture", "fr", "en", "es", "tag_en", "tag_es"],
               [[d[k] for k in ("tag", "parent", "ordre", "couverture", "fr", "en", "es", "tag_en", "tag_es")]
                for d in dossiers])
        ecrire(DOSSIER / "langues" / "categories.csv", ["tag", "fr", "en", "es", "tag_en", "tag_es"],
               [[d[k] for k in ("tag", "fr", "en", "es", "tag_en", "tag_es")] for d in dossiers])
    print("%d dossier(s) sur coccos.org%s" % (len(dossiers), "" if verifier else " — arbre.csv écrit"))
    for d in dossiers:
        print("  %s%s  (%d vignette(s)%s)" % ("    " if d["parent"] else "", d["fr"], len(d["vignettes"]),
                                           ", couverture " + d["couverture"] if d["couverture"] else ""))
    problemes = ecarts(dossiers)
    if problemes:
        print("\n%d écart(s) entre coccos.org et vignettes.csv :" % len(problemes))
        for p in problemes:
            print("  - " + p)
        sys.exit(1)
    print("Aucun écart : vignettes.csv range les vignettes comme coccos.org.")


if __name__ == "__main__":
    main()
