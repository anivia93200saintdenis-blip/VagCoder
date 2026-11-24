# Comment compiler et installer VagCoder

## Étape 1 — Mettre le code sur GitHub

1. Créer un compte sur **github.com** si tu n'en as pas
2. Créer un **nouveau dépôt privé** (Private repository) nommé `VagCoder`
3. Sur ton PC Windows, ouvrir un terminal (PowerShell ou CMD) :

```powershell
# Installer Git si pas déjà fait : https://git-scm.com/download/win
cd C:\Users\TonNom\Desktop   # ou là où tu veux mettre le projet
git init VagCoder
cd VagCoder
# Copier tous les fichiers du projet dans ce dossier
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/TON_USERNAME/VagCoder.git
git push -u origin main
```

---

## Étape 2 — Lancer la compilation sur GitHub Actions

1. Aller sur ton dépôt GitHub → onglet **Actions**
2. Tu verras le workflow **"Build VagCoder IPA"**
3. Cliquer sur **"Run workflow"** → **"Run workflow"** (bouton vert)
4. Attendre ~5-10 minutes que la compilation se termine ✅

---

## Étape 3 — Télécharger l'IPA

1. Dans l'onglet **Actions**, cliquer sur la dernière exécution réussie
2. Tout en bas de la page, dans la section **Artifacts**
3. Cliquer sur **VagCoder-IPA** pour télécharger le `.zip`
4. Extraire le `.zip` → tu obtiens `VagCoder.ipa`

---

## Étape 4 — Installer sur iPhone/iPad avec Sideloadly

1. Ouvrir **Sideloadly** sur ton PC Windows
2. Brancher ton iPhone/iPad en USB et **faire confiance à l'ordinateur** si demandé
3. Glisser le fichier `VagCoder.ipa` dans la fenêtre Sideloadly
4. Entrer ton **Apple ID** (le même que ton compte développeur gratuit)
5. Cliquer sur **Start**
6. Sideloadly va :
   - Télécharger les certificats de signature
   - Signer l'app avec ton compte
   - L'installer sur ton appareil

> ⚠️ **Avec un compte gratuit**, l'app expire après **7 jours**. 
> Il suffit de refaire l'étape 4 pour re-signer (l'IPA ne change pas, tu n'as pas à recompiler).

---

## Étape 5 — Première ouverture

1. Sur iPhone/iPad : **Réglages → Général → VPN et gestion de l'appareil**
2. Trouver ton Apple ID → **Faire confiance**
3. Ouvrir VagCoder ✅

---

## Modifier le code

Le code se modifie avec **VS Code** (gratuit) sur Windows :

1. Télécharger VS Code : https://code.visualstudio.com
2. Installer l'extension **Swift** (chercher "Swift" dans les extensions)
3. Ouvrir le dossier `VagCoder` dans VS Code
4. Les fichiers à modifier le plus souvent :
   - **`VAG/CodingOptions.swift`** → Ajouter de nouvelles options
   - **`VAG/VINDecoder.swift`** → Ajouter des modèles de voiture
5. Après modification : `git add . && git commit -m "Ma modification" && git push`
6. GitHub Actions recompile automatiquement → télécharger le nouvel IPA

---

## UUID BLE de ton adaptateur (si connexion impossible)

Si l'app ne trouve pas ton MacLean BLE, ouvre **`BLE/BLEManager.swift`** 
et regarde les lignes 25-26 :

```swift
private let serviceUUID = CBUUID(string: "FFE0")
private let characteristicUUID = CBUUID(string: "FFE1")
```

Les UUID `FFE0` / `FFE1` sont les plus courants pour les ELM327 BLE.
Si ton adaptateur utilise autre chose (par exemple `FFF0`/`FFF1`), 
modifie ces deux lignes et recompile.

Pour trouver les vrais UUID de ton adaptateur : utiliser l'app gratuite 
**"nRF Connect"** (App Store) → scanner → cliquer sur ton MacLean → 
les UUID des services et caractéristiques sont listés.
