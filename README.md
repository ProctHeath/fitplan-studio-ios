<div align="center">

<img src="docs/banniere.jpg" alt="FitPlan Studio : trois écrans de l'app, nutrition, résumé et progrès" width="100%">

<br>

![iOS 26+](https://img.shields.io/badge/iOS-26%2B-000000?style=for-the-badge&logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-0A84FF?style=for-the-badge&logo=swift&logoColor=white)
![Zéro dépendance](https://img.shields.io/badge/d%C3%A9pendances-0-30D158?style=for-the-badge)
![Données locales](https://img.shields.io/badge/donn%C3%A9es-100%20%25%20locales-FF375F?style=for-the-badge)

**Un coach dans la poche : des programmes adaptés, des repas suivis au gramme près et des progrès qui se voient.**
<br>
Sans compte, sans pub, sans abonnement.

[Aperçu](#-aperçu) · [Fonctionnalités](#-fonctionnalités) · [Calculs](#-les-calculs) · [Installation](#-installation) · [Architecture](#-architecture)

</div>

---

## 📱 Aperçu

<div align="center">
<table>
<tr>
<td align="center" width="20%"><img src="docs/resume.png" width="100%" alt="Résumé du jour avec les anneaux"><br><sub><b>Résumé</b></sub></td>
<td align="center" width="20%"><img src="docs/programmes.png" width="100%" alt="Liste des programmes"><br><sub><b>Programmes</b></sub></td>
<td align="center" width="20%"><img src="docs/chrono.png" width="100%" alt="Séance en cours, repos lancé"><br><sub><b>Séance</b></sub></td>
<td align="center" width="20%"><img src="docs/nutrition.png" width="100%" alt="Repas de la journée"><br><sub><b>Nutrition</b></sub></td>
<td align="center" width="20%"><img src="docs/progres.png" width="100%" alt="Graphiques sur 30 jours"><br><sub><b>Progrès</b></sub></td>
</tr>
</table>
<sub>Captures réalisées avec un profil fictif.</sub>
</div>

## ✨ Fonctionnalités

| | |
|---|---|
| 🏋️ **Entraînement** | 5 programmes prêts à l'emploi et autant de séances perso que tu veux (Push, Pull, Jambes…), avec leur icône et leur couleur. L'app conseille le bon selon ton niveau, ton objectif et ton matériel. |
| ⏱️ **Séance guidée** | Un écran par série, en plein écran : le nom de l'exercice, un « 3, 2, 1 », puis le repos qui se lance tout seul. La série suivante part quand tu veux. |
| 💪 **Performances** | Répétitions et poids se règlent pendant la série. Chaque série est gardée et comparée à ce qui était prévu, et l'app te rappelle ta dernière fois. |
| 🏝️ **Dynamic Island** | Le repos défile dans la Dynamic Island et sur l'écran verrouillé, avec des boutons pour valider une série sans rouvrir l'app. Une notification sonne à la fin. |
| 🥗 **Nutrition** | Recherche par nom, marque ou code-barres dans [Open Food Facts](https://fr.openfoodfacts.org), et 78 aliments courants disponibles hors ligne. |
| 📷 **Photo du repas** | L'iPhone reconnaît les aliments courants, tu coches les bons et tu règles les poids. Gratuit, sans internet, avec les 3 277 aliments de la table [Ciqual](https://ciqual.anses.fr) de l'Anses. |
| 📊 **Progrès** | Calories dépensées et mangées, durée, séries de jours, sur la semaine ou sur 30 jours. |
| 🎯 **Objectifs personnels** | Calories, protéines, glucides et lipides calculés à partir de ton profil. |
| 🔒 **Vie privée** | Tout reste sur l'iPhone. Tes photos de repas sont analysées sur place et ne sont pas gardées. Seul le texte d'une recherche d'aliment est envoyé à Open Food Facts. |

## 🎨 Une icône, quatre visages

Dessinée en deux couches de verre avec Icon Composer : iOS choisit lui-même la bonne version.

<div align="center">
<table>
<tr>
<td align="center"><img src="docs/icone-jour.png" width="96" alt="Icône de jour"><br><sub>Jour</sub></td>
<td align="center"><img src="docs/icone-nuit.png" width="96" alt="Icône de nuit"><br><sub>Nuit</sub></td>
<td align="center"><img src="docs/icone-transparent.png" width="96" alt="Icône transparente"><br><sub>Transparent</sub></td>
<td align="center"><img src="docs/icone-teinte.png" width="96" alt="Icône teintée"><br><sub>Teinté</sub></td>
</tr>
</table>
</div>

## 🧮 Les calculs

| Quoi | Comment |
|---|---|
| **Métabolisme de base** | Formule de Mifflin-St Jeor |
| **Maintien du poids** | Base × activité de la journée hors sport (1,4 / 1,6 / 1,8) + dépense moyenne des séances |
| **Perte de poids** | −20 %, 500 kcal au plus, avec un plancher de 1 500 kcal (homme) ou 1 200 kcal (femme) |
| **Prise de masse** | +10 %, 300 kcal au plus |
| **Protéines** | 1,8 g/kg en perte de poids ou prise de masse, sinon 1,4 g/kg |
| **Dépense d'une séance** | MET × 3,5 × poids ÷ 200 × minutes prévues × part des séries faites. Le temps passé entre les séries ne compte pas |

> [!IMPORTANT]
> L'app ne propose jamais de manger moins que ses besoins à une personne mineure ou déjà mince (IMC sous 18,5).
> Ces valeurs sont des estimations : elles ne remplacent pas l'avis d'un médecin ou d'un diététicien.

## 🚀 Installation

**Il faut** un Mac avec Xcode 26 ou plus récent, et un simulateur ou un iPhone sous iOS 26 ou plus récent.

```bash
git clone https://github.com/TechXCorp/fitplan-studio-ios.git
cd fitplan-studio-ios
open FitPlanStudio.xcodeproj
```

Choisis un simulateur, puis lance avec <kbd>⌘</kbd> <kbd>R</kbd>.

### 📲 Sur ton iPhone

Pas besoin de l'App Store ni de compte payant : suis le **[tuto pas à pas](docs/INSTALLER-SUR-IPHONE.md)**, du mode développeur à la première ouverture. Les nouveautés de chaque version sont dans les [Releases](https://github.com/TechXCorp/fitplan-studio-ios/releases).

## 🏗 Architecture

```mermaid
flowchart LR
    UI["🖼️ Écrans SwiftUI"] <--> Store["🧠 DataStore<br/>@Observable"]
    Store --> Plan["🎯 NutritionPlan"]
    Store --> Stats["📊 FitnessStats"]
    Store <--> Files[("💾 FileStorage<br/>JSON local")]
    UI --> OFF["🌐 OpenFoodFacts"]
    Lib["📚 ProgramLibrary<br/>CommonFoods"] --> Store
```

- **Une seule source de données.** Les statistiques et les objectifs sont recalculés quand les données changent, jamais pendant l'affichage.
- **Des calculs indépendants de l'interface.** Les formules n'importent pas SwiftUI et se testent à part.
- **Rien ne tourne au repos.** Pas d'animation de fond, des listes natives, des sauvegardes hors du fil principal.
- **Aucune donnée perdue.** Les anciens profils restent lisibles, et un fichier abîmé est mis de côté au lieu d'être écrasé.

Les conventions du projet sont décrites dans [`AGENTS.md`](AGENTS.md).

## 🤖 Et sur Android ?

La même app existe en Flutter, sans l'analyse photo, avec les mêmes calculs et les composants d'origine d'Android : [`fitplan-studio-android`](https://github.com/TechXCorp/fitplan-studio-android).

---

<div align="center">
<b>© 2026 TECHXCORP Dev Ind. All rights reserved.</b><br>
<sub>Installation autorisée pour un usage personnel uniquement, voir la <a href="LICENSE">licence</a>. Contact : <a href="mailto:contact@techxcorp.dev">contact@techxcorp.dev</a></sub><br>
<sub>Données alimentaires : <a href="https://fr.openfoodfacts.org">Open Food Facts</a>, sous licence <a href="https://opendatacommons.org/licenses/odbl/1-0/">ODbL</a>, et Anses. 2025. Table de composition nutritionnelle des aliments <a href="https://ciqual.anses.fr">Ciqual</a>.</sub>
</div>
