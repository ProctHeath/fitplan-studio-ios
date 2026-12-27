# 📲 Installer FitPlan Studio sur ton iPhone

L'app n'est pas sur l'App Store. Tu peux l'installer toi-même avec Xcode et un compte Apple **gratuit**.

> [!NOTE]
> Compte environ une heure la première fois, surtout à cause du téléchargement de Xcode. Ensuite, une réinstallation prend quelques minutes.

## Ce qu'il te faut

- Un **Mac** avec [Xcode 26](https://apps.apple.com/app/xcode/id497799835) ou plus récent
- Un **iPhone** sous iOS 26 ou plus récent
- Un **câble** pour relier les deux
- Un **compte Apple**, le même que pour l'App Store

Il n'y a pas de solution équivalente avec Xcode sur Windows : il n'existe que sur Mac.

## 1. Récupérer le projet

Dans l'app Terminal du Mac :

```bash
git clone https://github.com/ProctHeath/fitplan-studio-ios.git
cd fitplan-studio-ios
open FitPlanStudio.xcodeproj
```

Sans Terminal : sur la page du dépôt, clique sur **Code**, puis **Download ZIP**. Décompresse le fichier et ouvre `FitPlanStudio.xcodeproj`.

## 2. Ajouter ton compte Apple à Xcode

1. Dans Xcode, ouvre **Xcode → Settings…**, puis l'onglet des comptes (**Accounts** ou **Apple Accounts**).
2. Clique sur **+** et connecte-toi avec ton compte Apple.

Xcode crée alors une équipe gratuite à ton nom, suivie de **(Personal Team)**.

## 3. Signer l'app à ton nom

1. Dans la colonne de gauche, clique sur **FitPlanStudio**, tout en haut.
2. Sous **TARGETS**, choisis **FitPlanStudio**, puis l'onglet **Signing & Capabilities**.
3. Coche **Automatically manage signing**.
4. Dans **Team**, choisis ton équipe **(Personal Team)**.
5. Dans **Bundle Identifier**, remplace `fitplan.studio.ios` par un identifiant à toi, par exemple `com.tonprenom.fitplan`.
6. Sous **TARGETS**, choisis maintenant **FitPlanActivite** (la Dynamic Island) et refais les étapes 3 et 4.
7. Son **Bundle Identifier** doit être celui de l'étape 5 suivi de `.activite`, par exemple `com.tonprenom.fitplan.activite`.

> [!IMPORTANT]
> Les étapes 5 et 7 sont obligatoires : chaque identifiant n'appartient qu'à une seule équipe Apple. Utilise seulement des lettres, des chiffres, des points et des tirets.

## 4. Brancher l'iPhone et activer le mode développeur

1. Relie l'iPhone au Mac, déverrouille-le et touche **Se fier** si la question apparaît.
2. Dans Xcode, choisis ton iPhone dans la liste des appareils, en haut de la fenêtre.
3. Sur l'iPhone, ouvre **Réglages → Confidentialité et sécurité → Mode développeur**, tout en bas.
4. Active-le. L'iPhone **redémarre**.
5. Après le redémarrage, déverrouille-le et confirme avec **Activer**.

> [!TIP]
> « Mode développeur » n'apparaît pas ? Laisse l'iPhone branché avec Xcode ouvert, puis ferme et rouvre Réglages.

## 5. Lancer l'installation

1. Dans Xcode, clique sur ▶︎ ou appuie sur <kbd>⌘</kbd> <kbd>R</kbd>.
2. Si le Mac demande l'accès au trousseau, entre le mot de passe **de ta session Mac**.

La première fois, Xcode peut passer plusieurs minutes à préparer l'iPhone.

## 6. Autoriser l'app sur l'iPhone

Au premier lancement, iOS affiche **« Développeur non approuvé »**. C'est normal.

1. Ouvre **Réglages → Général → VPN et gestion de l'appareil**.
2. Touche ton compte Apple, puis **Faire confiance**.
3. Ouvre **FitPlan Studio** depuis l'écran d'accueil.

L'iPhone doit être connecté à Internet pour cette vérification. C'est installé 🎉

## ⏳ Les limites d'un compte gratuit

- L'app cesse de s'ouvrir **au bout de 7 jours**. Rebranche l'iPhone et refais l'étape 5 pour la relancer.
- **Ne supprime pas l'app avant** : réinstaller par-dessus garde tes données, la supprimer les efface.
- Tu peux avoir **3 apps** installées de cette façon en même temps.

Avec le programme développeur payant d'Apple, l'app reste valable un an.

## 🛠 En cas de problème

| Message ou symptôme | Solution |
|---|---|
| *Failed to register bundle identifier* | L'identifiant est déjà pris. Choisis-en un autre à l'étape 3. |
| *Signing requires a development team* | Aucune équipe n'est choisie. Reprends l'étape 3, pour les deux cibles. |
| *Embedded binary's bundle identifier is not prefixed…* | L'identifiant de **FitPlanActivite** doit commencer par celui de **FitPlanStudio** (étape 3, point 7). |
| *Developer Mode disabled* | Active le mode développeur (étape 4). |
| *Unable to launch… device was not unlocked* | Déverrouille l'iPhone et relance. |
| *iOS … is not installed* | Dans Xcode, ouvre **Settings → Components** et télécharge la version d'iOS demandée. |
| L'iPhone n'apparaît pas | Change de câble ou de port, déverrouille l'iPhone et touche **Se fier**. |
| L'app ne s'ouvre plus après quelques jours | Les 7 jours sont passés. Refais l'étape 5. |

Les intitulés peuvent changer un peu selon ta version de Xcode et d'iOS.

---

[← Retour au README](../README.md)
