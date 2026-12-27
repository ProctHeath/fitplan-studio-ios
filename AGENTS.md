## Goal
- FitPlan Studio : app fitness native iOS (SwiftUI), en français, au design proche des apps Apple (Forme, Santé)

## Constraints & Preferences
- SwiftUI pur, aucune dépendance externe, iOS 26+
- Interface en français, tutoiement
- Composants natifs (`List`, `Form`, `Tab`, Swift Charts, `.glassProminent`) et couleurs système. Pas de dégradés néon, pas d'animation de fond permanente, pas de matériau flou par carte : c'est ce qui rendait l'ancienne version lente
- Thème sombre forcé dans `FitPlanStudioApp` ; les couleurs étant système, le mode clair reste possible
- La version Flutter (`~/fitplan_studio_2`) sert à Android uniquement

## Architecture
- `DataStore` (`@Observable`) : seule source de données. Les valeurs dérivées (`stats`, `plan`, `todayMeals`…) sont recalculées quand leurs données changent, jamais dans les vues
- `FileStorage` : JSON dans Application Support, écriture hors du fil principal. Relit les anciennes données de `UserDefaults` si aucun fichier n'existe
- `NutritionPlan` / `Energy` : formules. `FitnessStats` : statistiques. Aucune ne dépend de SwiftUI
- `ProgramLibrary` : programmes intégrés, recommandation, suggestions. Leur contenu vient toujours du code ; seuls les exercices cochés et le programme perso sont sauvegardés
- `CommonFoods` : aliments courants hors ligne (moyennes pour 100 g). `OpenFoodFacts` : recherche en ligne et code-barres

## Calculs
- Métabolisme de base : Mifflin-St Jeor
- Maintien = base × PAL de la journée hors sport (EFSA : 1,4 / 1,6 / 1,8) + dépense moyenne des séances (MET - 1)
- Perte de poids : -20 %, 500 kcal au plus, jamais sous 1500 (homme) / 1200 (femme) ; pas de déficit avant 18 ans ni sous un IMC de 18,5
- Prise de masse : +10 %, 300 kcal au plus
- Protéines 1,8 ou 1,4 g/kg (poids plafonné à un IMC de 25), lipides 30 %, glucides pour le reste
- Séance : MET × 3,5 × poids / 200 × minutes

## Règles
- Tout champ ajouté à un modèle sauvegardé doit être facultatif au décodage : un `decode` strict a déjà fait perdre des profils
- Icône : `AppIcon.icon` (Icon Composer), deux couches SVG. iOS en tire seul les versions jour, nuit, transparente et teintée. Si elle change, réexporter `Logo.imageset` (écran de bienvenue). Ne pas utiliser `setAlternateIconName`, qui affiche une alerte
- Open Food Facts : citer la source (licence ODbL), n'envoyer que le texte recherché
- Nouveau fichier Swift : l'ajouter aussi dans `project.pbxproj` (groupe manuel)

## Known Issues
- Le dossier `AlternateIcons/` (ancien logo) ne sert plus et peut être supprimé
