# EditStatusMechanics — configuration externe (EU / NA)

Cette version ne requiert **aucune saisie de valeurs dans SkyTemple**.

## Contenu
- `status_settings.json` : tous les 176 paramètres, modifiables dans VS Code, Notepad++ ou Bloc-notes.
- `build_status_preset.py` : fabrique le patch autonome, sans dialogue de paramètres.
- `EditStatusMechanics.skypatch` : patch original servant de modèle.
- `EditStatusMechanicsPreset.skypatch` : exemple déjà compilé avec les deux réglages de brûlure.
- `status_parameters.csv` : catalogue des paramètres, valeurs min/max, descriptions de l'interface.

## Modifier les paramètres sous Windows
1. Ouvrir `status_settings.json` et remplacer les nombres désirés. Exemple :
   ```json
   "VAL_BURN_DAMAGE": 0,
   "VAL_BURN_DAMAGE_MULTIPLIER": 256,
   "SLEEP_TURN_RANGE_MIN": 5,
   "SLEEP_TURN_RANGE_MAX": 8
   ```
2. Ouvrir PowerShell dans le dossier contenant ces fichiers.
3. Lancer `python .\build_status_preset.py`.
4. Copier le nouveau `EditStatusMechanicsPreset.skypatch` dans le dossier des patches de la ROM (à la place de la version précédente).
5. Dans SkyTemple, sélectionner **EditStatusMechanicsPreset** dans **Patches > ASM > Others**, et appliquer.
6. Sauvegarder la ROM, puis tester.

Un paramètre égal à `-1` **ne touche pas** les octets correspondants de la ROM. Les valeurs non renseignées dans le JSON valent également `-1`.

**Le générateur ne modifie pas la ROM directement.** Il remplace les variables de paramètres dans l'ASM par des nombres, supprime tous les champs `<Param>` de `config.xml` et change l'ID du patch en `EditStatusMechanicsPreset`. SkyTemple doit donc afficher un patch sans formulaire de 176 champs. Le comportement complet dans SkyTemple 1.8.4 n'a pas été testé ici.

## Exemples de brûlure
- `VAL_BURN_DAMAGE = 0` : dégâts périodiques natifs mis à zéro.
- `VAL_BURN_DAMAGE_MULTIPLIER = 256` : puissance d'attaque à 100 % (8.8 fixed point).

Ces deux valeurs sont déjà présentes dans le JSON fourni et dans le `.skypatch` exemple. D'autres effets natifs (messages, animation, minimum de dégâts) peuvent encore subsister : tester en jeu.

## Important
- Garder `EditStatusMechanics.skypatch` dans ce dossier pour reconstruire le preset ; il ne faut pas installer les deux versions si cela crée une ambiguïté dans les tests.
- SkyTemple peut garder la liste des patches en cache : relancer SkyTemple après remplacement de `.skypatch` si besoin.
- Sauvegarder la ROM avant toute nouvelle application.
- Une modification de `.skypatch` n'altère pas rétroactivement une ROM déjà sauvegardée : il faut réappliquer le patch.
- Le preset garde `is_applied() == False` pour autoriser des réapplications.
