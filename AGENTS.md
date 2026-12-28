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
- `ProgramLibrary` : programmes intégrés, recommandation, suggestions. Leur contenu vient toujours du code ; seules les séries faites (`completedSets`) et les séances perso (`isCustom`, en nombre libre) sont sauvegardées
- `ActiveWorkout` (dans `DataStore`) : séance en cours, sauvegardée et reprise pendant 4 h. Toute la logique série → repos → série suivante est dans `DataStore`, qui la décrit en `WorkoutState` (étape en cours et étape suivante)
- Déroulé : présentation de l'exercice (`intro`) → série → repos → `ready`. Seul le repos démarre seul : l'utilisateur lance chaque série
- `WorkoutState` est affiché par `WorkoutPlayerView` (plein écran), `MiniPlayer`, l'écran verrouillé et la Dynamic Island. Leurs boutons passent tous par `DataStore.perform(_:)`
- `Router` : onglet, navigation et ouverture du lecteur. Lancer une séance passe toujours par `Router.play`
- `CountdownRing` : décompte animé par Core Animation. Ne pas le remplacer par `ProgressView(timerInterval:)`, qui avance par à-coups
- Le repos garde une couleur différente de celle de la séance (`WorkoutStage.tint`)
- `WorkoutAlerts` : notifications et activité en direct. L'app étant suspendue en arrière-plan, rien ne peut la réveiller à la fin d'un décompte : les notifications sont programmées d'avance et l'activité passe seule à l'étape suivante grâce à `staleDate`, qu'iOS applique avec jusqu'à une minute de retard
- `FitPlanActivite` : cible d'extension. `WorkoutStage`, `ProgramStyle` et `WorkoutActivity` sont compilés dans les deux cibles ; `ACTIVITY_EXTENSION` est défini dans l'extension
- `ProgramStyle` : icônes et couleurs des séances perso. Leurs noms sont enregistrés et communs avec Android : ne pas les renommer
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
- Release : mettre à jour la version dans les deux `Info.plist` et le projet, puis envoyer l'étiquette annotée `vX.Y.Z`. Son message devient le texte de la release (`.github/workflows/release.yml`). Ne jamais publier d'app signée
- L'identifiant de `FitPlanActivite` doit commencer par celui de l'app
- Nouveau fichier Swift : l'ajouter aussi dans `project.pbxproj` (groupe manuel)

## Known Issues
- Le dossier `AlternateIcons/` (ancien logo) ne sert plus et peut être supprimé
