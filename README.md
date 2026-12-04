# PS1chat
Un chat anonyme dans powershell !


-> comment procéder à l'installation :
télécharger le fichier "script.ps1"
mettez le script.ps1 dans vos "téléchargement" (normalement enregistré par défaut)
clique droit puis "exécuter avec PowerShell"

----- EN CAS DE BLOCAGE -----

**Première possibilité**

tapez sur votre clavier "Win+R"
puis cherchez "powershell" - appuyez sur votre touche entré

tapez la commande suivante :

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$HOME\Downloads\script.ps1"

**dans le cas d'une erreur Notez que le fichier doit se trouver dans Téléchargement et son nom correct doit être "script.ps1"**

-----
**Seconde possibilité**

Un fichier ps1 téléchargé depuis internet peut être bloqué.
- Allez dans votre explorateur de fichier
- Clique droit < Nouveau + < Document texte
- copiez le contenu du fichier script.ps1 présent dans le repository dans votre nouveau document texte.
- Tapez Maj+S et nommez le fichier script.ps1
- Puis clique droit < Exécuter avec PowerShell

------- INFOS UTILES ---------
#  PowerShell IRC Chat

Un petit client IRC développé entièrement en **PowerShell**, permettant à plusieurs utilisateurs de communiquer en temps réel depuis leur terminal, sans interface graphique ni dépendance externe.

## Fonctionnement

Le programme repose sur une connexion TCP avec un serveur IRC, actuellement `irc.libera.chat`, sur le port `6667`.

Chaque utilisateur lance le script sur son ordinateur. Le programme génère automatiquement un pseudonyme aléatoire à partir de deux mots, puis se connecte au serveur et rejoint un salon IRC commun.

Une fois connecté, chaque participant peut échanger des messages et suivre l'activité des autres utilisateurs directement depuis son terminal.

### Cycle de fonctionnement

1. **Initialisation** : génération d'un pseudonyme aléatoire et configuration du salon.
2. **Connexion** : établissement d'une connexion TCP avec le serveur IRC.
3. **Authentification IRC** : envoi des commandes `NICK` et `USER`.
4. **Rejoindre le salon** : envoi automatique de la commande `JOIN`.
5. **Communication** : réception et envoi de messages en temps réel.
6. **Gestion de présence** : détection des arrivées, départs et changements de pseudonymes.
7. **Maintien de connexion** : échanges réguliers de `PING` / `PONG`.
8. **Déconnexion** : fermeture propre de la connexion avec `/quit` ou `exit`.

##  Fonctionnalités

- Génération automatique de pseudonymes.
- Messagerie IRC publique.
- Affichage des messages privés reçus.
- Suivi des utilisateurs présents dans le salon.
- Notifications de connexion et de déconnexion.
- Affichage dynamique du statut dans le titre de la fenêtre.
- Commande `/who` pour consulter les participants.
- Commande `/me` pour envoyer une action.
- Commande `/help` pour afficher les commandes disponibles.
- Détection des pertes de connexion.
- Journalisation horodatée des événements dans le terminal.

##  Commandes disponibles

| Commande | Description |
|---|---|
| `/who` | Affiche les utilisateurs présents |
| `/me <action>` | Envoie une action IRC |
| `/help` | Affiche l'aide |
| `/quit` | Quitte le salon et ferme la connexion |
| `exit` | Alternative à `/quit` |

##  Technologies utilisées

- **PowerShell** : logique du programme et interface terminal.
- **.NET TCPClient** : communication réseau.
- **IRC Protocol** : échanges avec le serveur IRC.
- **System.IO.StreamReader / StreamWriter** : gestion des flux réseau.

##  Installation et lancement

1. Télécharger le fichier `script.ps1`.
2. Modifier les paramètres de configuration en début de fichier :
   - `$salon` : nom du salon IRC.
   - `$mots` : liste des mots utilisés pour générer les pseudonymes.
3. Autoriser l'exécution du script si nécessaire.
4. Lancer PowerShell et exécuter :

```powershell
.\script.ps1
```

##  Sécurité et limites

Le projet utilise actuellement une connexion IRC classique sur le port `6667`, sans chiffrement TLS.

Les messages et les échanges réseau ne bénéficient donc pas de chiffrement de transport. **Ne partagez EN AUCUN CAS des informations sensibles (mot de passe, adresse, mail, prénom, etc.)**.

---
*Lien utile : 'https://libera.chat/'*
**Projet collectif Powershell IRC by Armand et Johan**
