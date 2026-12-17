# AlgoMentor

Tuteur personnel d'algorithmique (Android et Windows).

## Obtenir l'application
1. Crée un dépôt GitHub **privé** (il contient les cours du professeur).
2. Envoie tout le contenu de ce dossier, **y compris `.github`** :

       git init -b main
       git add .
       git commit -m "AlgoMentor"
       git remote add origin URL_DE_TON_DEPOT
       git push -u origin main

3. Onglet **Actions** > dernier build > **Artifacts** : télécharge l'APK et le ZIP Windows.
4. Pour une version dans **Releases** : `git tag v1.0.0 && git push origin v1.0.0`

Windows : extrais tout le ZIP puis lance `algomentor.exe` (garde les fichiers ensemble).

## Premier lancement
Réglages > choisis le fournisseur > colle ta clé > bouton liste pour choisir un modèle > Enregistrer.
L'usage d'une API peut être payant : vérifie le tarif et les quotas du fournisseur.
Ne mets jamais ta clé dans le code ni sur GitHub.

## Photos
Joins une photo nette et bien éclairée. Le modèle choisi doit accepter les images.
La photo est envoyée au fournisseur de l'API et n'est pas gardée après fermeture.

## Mises à jour Android (facultatif)
Sans clé stable, chaque nouvel APK oblige à désinstaller l'ancien. Pour l'éviter :

    keytool -genkeypair -keystore debug.keystore -storepass android -keypass android \
      -alias androiddebugkey -keyalg RSA -validity 10000 -dname "CN=AlgoMentor"
    base64 -w0 debug.keystore

Copie le résultat dans le secret GitHub `DEBUG_KEYSTORE_BASE64`.

## Limites
- L'agent n'est pas ré-entraîné : il reçoit des consignes et les pages du cours proches de ta question.
- La restriction à l'algorithmique repose sur ces consignes ; elle n'est pas infaillible.
- Il peut se tromper : vérifie avec ton cours.

## Données et sécurité
- Conversations et mémoires : fichier chiffré AES-256-GCM sur l'appareil, clé dans le coffre du système.
- Clés API : coffre du système.
- Tes messages, photos et mémoires sont envoyés au fournisseur d'IA choisi pour obtenir la réponse.
- Désinstaller l'application efface ces données.
- Les icônes des fournisseurs sont téléchargées une fois via le service d'icônes de Google.
- Lecture à voix haute : une voix française doit être installée sur l'appareil.
