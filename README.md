# Royale • RGpoker

Texas Hold’em privé pour 2 à 100 inscrits sur une ou plusieurs tables de 10 joueurs maximum (capacité de production à qualifier). Uniquement des jetons fictifs. Client Godot 4.4.1 en GDScript et serveur autoritaire Node.js 24. La version Web compilée se trouve dans `server/web`. Le serveur diffuse le jeu et les WebSockets sur le même port.

## Accès du propriétaire

Définir **OWNER_KEY** sur le service Railway dans Variables avant de lancer une table. Choisir exactement huit chiffres, garder la valeur secrète et redéployer. Sans cette variable, toute création est refusée. Ne jamais placer le code dans le client, le dépôt, un lien ou une capture. Utiliser uniquement le domaine HTTPS de confiance. La personne qui connaît ce secret peut créer une table.

En local, créer server/.env avec une ligne OWNER_KEY suivie du signe égal et du code privé. npm start lit ce fichier. Pour Docker ou les scripts de test manuels, exporter OWNER_KEY dans l’environnement du terminal. Utiliser un code de test distinct pour les tests. Les tests Node génèrent leur propre code.

1. Le propriétaire saisit son code privé dans Créer un salon. Le serveur génère une invitation à quatre chiffres, zéros initiaux compris.
2. Les invités choisissent Rejoindre et saisissent uniquement les quatre chiffres. Par défaut, les inscriptions ferment au lancement. Le propriétaire doit être connecté pour accueillir de nouveaux joueurs avant le départ et lancer le tournoi.
3. Une interruption réseau déclenche une reprise automatique. Après rechargement, saisir de nouveau les quatre chiffres sur le même navigateur et le même profil. Le serveur vérifie aussi un jeton de session enregistré localement. Un autre profil avec le même pseudo ne peut pas reprendre la place. Ce mécanisme identifie la session, sans identification matérielle. Un jeton copié peut donner accès à la place. Ne pas utiliser la navigation privée.
4. Si le propriétaire se déconnecte, les joueurs continuent le tournoi en cours. Lui seul peut lancer la revanche. Quitter volontairement le salon avant le début ou après la finale ferme la table. Un changement du secret invalide les anciens droits de lancement. Les tournois déjà lancés peuvent se terminer.

## Piloter une partie

Dès la création du salon et à chaque revanche, l’hôte voit **Choisis ton mode de jeu**. Sélectionner un format de tournoi et une variante de Hold’em, puis **Valider le mode**. Le salon affiche le choix accepté par le serveur. Les invités peuvent consulter les règles. Seul l’hôte peut les modifier avant le départ, avec le bouton bleu **Mode de jeu**. Un changement validé remet les joueurs en attente de confirmation.

Les huit formats acceptent No Limit, Pot Limit, Tapis ou Fold, Bomb Pot et Mix. Changer seulement la variante conserve le capital et les niveaux personnalisés. Le serveur fixe la règle active à chaque main.

Consulter les [règles à la table](REGLES.md) pour les mises, les pots, les déconnexions et les formats.

Dans le salon, le propriétaire ouvre **Gérer**. Le réglage initial est de 20 000 jetons avec blindes 10/20. Les options de capital sont 5 000, 10 000, 20 000 et 50 000 jetons. Les départs possibles sont 10/20, 20/40 ou 50/100. Un changement de capital ou de niveau réinitialise les accords. Le verrou bloque les nouvelles entrées et préserve le retour des invités déjà inscrits. L’hôte peut retirer un invité qui n’est pas encore prêt. Sa session est invalidée et les entrées gardent leur réglage. Après une réouverture, toute personne ayant le code peut à nouveau demander une place.

Le format classique utilise par défaut des niveaux de quatre minutes. La hausse s’applique à la main suivante. Les anciennes sauvegardes sans durée explicite reprennent à quatre minutes comme sur la version Railway précédente. Aucun arrêt automatique après 30 minutes.

**Gérer** permet de choisir 4, 6, 8 ou 10 places par table. Si le nombre de joueurs dépasse cette limite, le serveur répartit les sièges et attend la fin de toutes les mains pour transférer les joueurs et fusionner les tables. Les tables les plus rapides peuvent donc attendre. Le classement général reste disponible dans **Tournoi**.

Dans **Mode de jeu**, choisir Classique, Turbo, Hyper Turbo, Deep Stack, Heads-up, Bounty, Freezeout ou Sit & Go. Le Sit & Go démarre quand la table est pleine et tous les joueurs prêts. Le client Godot demande un compte à rebours de trois secondes avant la première distribution. Une déconnexion pendant ce délai renvoie au salon. Après la distribution, le jeu continue.

Les inscriptions tardives durent 5, 10 ou 20 minutes si activées, sauf en Heads-up et Sit & Go. Les nouveaux inscrits attendent la fin des mains en cours. Les recaves et l’add-on sont facultatifs et exclus du Freezeout. Les primes Bounty sont des points virtuels.

Le bouton **Profil** du salon affiche le bilan des tournois enregistrés depuis cette version. Le serveur stocke les résultats dans `DATA_DIR/results`. Chaque adversaire devancé rapporte un point et chaque titre dix points supplémentaires. Un identifiant local relie les parties sur ce navigateur. Changer de navigateur ou vider ses données peut faire perdre l’accès au profil.

La diffusion est désactivée par défaut. Le réglage **Public** autorise toute personne disposant du code du salon à observer avec 0, 15 ou 30 secondes de délai. Pour regarder, saisir le code dans **Rejoindre** puis choisir **Observer**. Le flux ne contient aucune carte de poche. Pour une partie privée sans spectateurs, conserver **Public fermé**.

À la table, **Tournoi** permet de consulter le classement provisoire, de parcourir les douze dernières mains terminées (tableau et gains par pot), ou de lire le journal des actions récentes. L’hôte peut y suspendre la partie, puis la reprendre au centre. Les deux chronomètres sont arrêtés pendant la pause. La coupure de la connexion de l’hôte met fin à une pause manuelle. Le délai de décision est de 30 secondes par défaut. L’hôte peut choisir 15, 30, 45 ou 60 secondes et une réserve individuelle de 0, 15, 30 ou 60 secondes. Le bouton + s active la réserve pour le tour courant. Le temps supplémentaire non consommé reste disponible.

Une pré-action s’annule à la rue suivante, après une pause ou à la reconnexion. Un suivi préparé exige un coût identique au moment de jouer. Le choix Parole ou fold reste valable en cas de relance.

La combinaison personnelle est calculée côté serveur dès le flop et transmise uniquement à son titulaire. Lorsqu’aucune mise supplémentaire n’est possible et que plusieurs joueurs restent, le serveur retourne leurs cartes et révèle chaque rue à 1,9 seconde d’intervalle. Les deux valeurs indiquent les chances de victoire seule et d’égalité pour le pot principal. Le calcul énumère tous les tableaux possibles avec les seules cartes révélées. Avant le flop, il utilise au maximum deux tâches simultanées et omet les résultats tardifs. Les cartes brûlées et couchées restent inconnues. Ce calcul indicatif n’intervient jamais dans le tirage ni dans les gains.

La table Club utilise le bleu saphir par défaut. Les anciens profils enregistrés en vert s’ouvrent aussi en bleu, en conservant l’ancienne préférence dans le fichier de configuration. Le choix Bordeaux reste actif. **Paramètres → Tapis** permet de choisir à nouveau chaque couleur. L’hôte peut imposer une couleur à tout le salon dans **Gérer → Format → Feutre**.

Dans **Paramètres**, choisir la table Club ou Croupière, les cartes à deux ou quatre couleurs, le son, le volume d’ambiance, les vibrations, le tapis et le dos des cartes. Les vibrations et le plein écran dépendent de la compatibilité du navigateur. Sur un téléphone compatible, le menu du navigateur permet d’ajouter le jeu à l’écran d’accueil. Il faut une connexion réseau pour jouer. Le conteneur précompresse les fichiers Web au moment de la construction.

## Jouer localement

Depuis la racine avec Docker

```sh
docker build -t royale .
docker run -e OWNER_KEY --name royale -p 8080:8080 -v royale-data:/data royale
```

Ou avec Node.js 24

```sh
cd server
npm ci
npm test
npm start
```

Ouvrir http://localhost:8080 dans deux profils de navigateur distincts. Choisir deux pseudonymes différents dans **Personnaliser mon personnage**. Le propriétaire crée le salon, l’autre entre le code. Chacun clique sur **Je suis prêt**, puis l’hôte lance la partie. Une seule connexion active par session. Deux onglets d’un même profil peuvent partager le stockage de Godot. Ne jamais transmettre son fichier de préférences.

## Railway

1. Créer un service depuis le dépôt GitHub RGpoker, branche main, à la racine. Le Dockerfile embarque le client Web. La dépendance ws est fournie pour une installation hors ligne contrôlée par le fichier de verrouillage.
2. **Avant la première partie, monter un volume persistant sur /data**. Prévoir des sauvegardes. Une seule réplique, une seule région. Ne pas utiliser plusieurs processus pour ce stockage par fichiers. Désactiver la mise en veille si le forfait le permet.
3. Railway fournit PORT. Le conteneur utilise 8080 par défaut, écoute sur toutes les interfaces et vérifie sa santé sur /health. Générer un domaine HTTPS dans Networking. Facultatif, définir ORIGIN sur l’origine exacte, par exemple https://exemple.up.railway.app sans barre finale, pour filtrer les origines Web.
4. Le navigateur déduit automatiquement wss du domaine HTTPS. Railway termine TLS. Pour les applications natives, renseigner wss://exemple.up.railway.app dans **Paramètres**. Ne jamais utiliser ws sur Internet.
5. Contrôler /health et le chargement du jeu. Depuis server après npm ci, exécuter `URL=wss://exemple.up.railway.app node soak.js` sur un service de test. Vérifier ensuite une partie à deux, la coupure du réseau et un redéploiement de test avec le volume. Ne pas redéployer pendant un vrai tournoi.

[Limites réseau Railway](https://docs.railway.com/networking/public-networking/specs-and-limits) · [Volumes](https://docs.railway.com/volumes)

### Comportement en cas de panne

Le serveur envoie un ping WebSocket toutes les 15 secondes. Le client envoie aussi un message toutes les 5 secondes. Après 16 secondes sans réponse, il remplace la connexion et tente de récupérer l’état complet. Les tentatives sont espacées progressivement, jusqu’à environ 10 secondes. Le jeton de reprise aléatoire de 256 bits reste dans user://royale.cfg. Seule son empreinte est conservée sur le serveur. Effacer les données du navigateur ou changer de domaine fait perdre l’accès à cette session.

Une coupure ne suspend pas le délai de réflexion. À expiration, le serveur choisit parole si possible, sinon abandon de la main. Il ne rejoue jamais automatiquement une mise. Le rôle de propriétaire reste fixe. Avant lancement, une place invitée déconnectée est libérée après 10 minutes. Après lancement elle reste réservée. Les tournois continuent même hors ligne. Les salons vides sans partie sont archivés après 24 h.

Les fichiers JSON privés contiennent le paquet et les mains. Chaque mutation est écrite et synchronisée dans un fichier temporaire puis renommée avant diffusion. Protéger les sauvegardes et ne jamais exposer /data. Les journaux, le filtrage des origines et la limitation de débit ne remplacent pas un audit de sécurité. Le code à quatre chiffres est une invitation à partager uniquement entre amis.

## Architecture et réglages

- `server/engine.js` gère les blindes, les mises, les tours, les pots et le classement. Mélange Fisher-Yates par crypto.randomInt. Évaluation des 21 choix de cinq cartes, puis comparaison des rangs et départage par kickers. Une mise excédentaire sans adversaire est rendue. Chaque niveau de contribution définit ses ayants droit. Le reste du partage est attribué dans le sens du jeu après le bouton.
- `server/server.js` traite create, join, resume, ready, start, chat, fold, check, call, raise, again et leave. Une relance contient le total visé pour la rue. Chaque action exige la bonne session, le bon siège, le bon tournoi et le numéro de séquence courant. Le serveur retire le paquet et les mains cachées de chaque réponse. Les spectateurs éliminés n’ont plus de tour.
- `client/main.gd` construit l’interface adaptative avec table verticale sur les téléphones en portrait, gère les préférences et les animations. Les cartes des spectateurs restent masquées tant qu’elles ne sont pas publiquement révélées. Les modes faible, moyen et élevé adaptent les animations. Le mode faible vise 30 images/s, les autres 60.
- Pour modifier les blindes, éditer levels (petites blindes) et blind dans engine.js. Les grosses blindes valent le double. Modifier levelMs pour les nouveaux tournois pour changer la durée en millisecondes. Le délai de décision est 30000 dans advance. Pour modifier les options de départ, tenir à jour la validation du serveur, les contrôles du salon et les tests. Ne pas modifier pendant un tournoi.
- Les douze portraits occupent quatre colonnes et trois lignes dans client/art/players.png. Garder les marges du fichier ou adapter actor et ses rectangles de découpe. La table et la croupière sont dans table.png, le décor dans lounge.png. Images originales générées pour le projet. Les effets de cartes et de jetons, la cloche et le fond de salle ont été générés pour ce jeu puis compressés au format Ogg Vorbis. La victoire utilise win.wav. La scène Club utilise arena.tscn, arena.png et club.png. Polices DejaVu, Cinzel et Outfit et licences dans art. Licence ws dans server/LICENSE-ws. [Licence Godot](https://godotengine.org/license/).

## Export

Importer client/project.godot dans Godot 4.4.1 et installer les modèles d’export correspondants. Conserver le rendu Compatibility. Après une modification, reconstruire le Web avant de pousser le dépôt.

```sh
cd client
godot --headless --import
godot --headless --export-release Web
```

- **Web** — le préréglage fourni, sans threads, écrit dans server/web. Servir via HTTP ou HTTPS. L’ouverture directe du HTML depuis le disque ne fonctionne pas.
- **Windows et macOS** — ajouter le préréglage correspondant, exporter et signer selon le système de distribution. Régler l’adresse WSS dans le menu.
- **Android** — installer OpenJDK 17 et Android SDK, configurer leurs chemins dans Godot, ajouter Android, activer la permission INTERNET, définir l’identifiant du paquet et la clé de signature. Exporter un APK de test ou un AAB signé.
- **iOS** — depuis macOS avec Xcode, ajouter iOS, renseigner Team ID et Bundle ID, exporter le projet Xcode, signer et tester sur appareil en paysage. Utiliser WSS avec un certificat valide.

## Vérification et limites

Le test de distribution et de mise s’exécute depuis la racine avec Godot 4.4.1.

```sh
godot --headless --fixed-fps 30 --path client --script ../tests/table_motion.gd
```

Le client anime la donne en deux tours à partir du premier siège encore en jeu à gauche du bouton. Les dos restent visibles jusqu’au retournement des seules cartes que le serveur communique à ce client. Un rafraîchissement reprend les mouvements en cours et une reconnexion présente directement l’état reçu. Les piles représentent différentes valeurs de jetons, avec une hauteur et un nombre de piles limités pour préserver la lisibilité. Le montant écrit indique toujours la valeur exacte. Le mode graphique faible affiche immédiatement les cartes et les mises.

`npm test` dans server couvre notamment les catégories, kickers, égalités, relances courtes cumulées, remboursements, pots multiples, éliminations, délais, duel, niveaux et conservation. Il teste également quatre heures d’horloge virtuelle avec restaurations, les réglages de l’hôte et le calcul des équités. Il simule 20 tournois pour chaque taille et lance un serveur temporaire sur le port 18977 avec dix clients et un redémarrage. Le script soak.js maintient dix connexions pendant 125 secondes. Le script restart.cjs redémarre volontairement un conteneur Docker de test nommé royale-qa, port local 18082, avec un volume. Ne jamais le lancer sur la production.

Les scripts tests/recover.py et tests/duel.py utilisent Python, Playwright et Chromium installé dans /usr/bin/chromium, avec le serveur local sur 8080. Le premier coupe silencieusement les messages puis recharge la page. Le second pilote un duel à tapis contre un client automatisé. Les durées et clics dépendent de la vitesse de rendu. Une égalité peut imposer une deuxième main.

Version jouable en validation. Les personnages sont des illustrations en buste avec mouvements simples. La croupière fait partie du décor de table. Il reste à créer les gestes articulés, les manipulations détaillées, les effets de finale cinématographiques et les sons enregistrés. Le rendu mobile, les exports natifs, la charge prolongée, la résistance aux pannes de stockage restent à qualifier. Les essais locaux ne garantissent pas une connexion permanente.


## Écrans et commandes tactiles

Le client recalcule la disposition lors des changements de taille. Le mode compact s’active sur mobile, en portrait, en dessous de 1 150 pixels de largeur ou de 615 pixels de hauteur, ainsi que sur les écrans plus carrés. Sur le Web les seuils utilisent les pixels CSS. Sur un téléphone tenu verticalement, la sélection du mode, le salon, ses réglages et la table restent en portrait. Certains écrans avant la création du salon utilisent le paysage.

Dans le salon, la couronne identifie l’hôte et la coche indique un joueur prêt. La jauge tient compte de tous les inscrits connectés et prêts, même sur les autres pages. Touche le code à côté du logo pour le copier. Le bouton **Mode de jeu** affiche la sélection validée. Les invités consultent **Règles du tournoi** au même endroit.

Sur la table Club, le montant doré sous le pseudo est le capital restant. Une pile et un montant sur le tapis indiquent la mise du tour en cours. Chat et Tournoi ouvrent des panneaux refermables avec le même bouton. Les commandes restent en bas. Le raccourci Tapis sélectionne le montant et la relance se confirme séparément.

Le haut-parleur à gauche de **Tournoi** coupe ou réactive le son sans fermer la table. **Tournoi → Audio** permet de choisir l’ambiance, son volume, les bruitages, les alertes et les vibrations. Le navigateur ou l’application mémorise ces choix localement.

Depuis la racine, lancer `godot --headless --path client --script ../tests/lobby_layout.gd` pour contrôler les limites et chevauchements des boutons du salon sur cinq tailles d’écran. Le test utilise des listes de joueurs simulées. Pour le parcours réseau de l’hôte et de l’invité, `tests/options.gd` accepte `OPTIONS_PORTRAIT=1` avec un serveur local de test et sa clé propriétaire.

Depuis la racine, lancer `python tests/responsive.py` avec le serveur local actif, Chromium, Pillow et Playwright Python. Le test ouvre un salon avec neuf autres clients, vérifie le tapis bleu sur cinq formats pendant la main puis actionne la relance tactile. Il écrit les captures dans /tmp/royale-*.png. Les essais dans Chromium ne remplacent pas une validation sur appareil physique.


## Contrôles avant toute livraison

- Vérifier le volume privé et sa sauvegarde hors ligne. Les fichiers de salon contiennent des cartes privées. Les fichiers history enregistrent les mains terminées et ne doivent pas être servis par HTTP. La fermeture archive le salon. Surveiller la croissance du volume.
- Vérifier /health puis /ready. Une sauvegarde signalée incohérente reste intacte, et /ready renvoie 503 pour permettre une investigation. Tester une copie isolée avant toute restauration. Une seule instance doit écrire dans le volume.
- Dans server, exécuter npm test puis node load.js. Le second script crée des serveurs locaux isolés et simule des sessions restaurées. Les inscriptions ordinaires restent limitées par adresse IP, notamment à 24 tentatives par minute. Tenir compte du Wi-Fi partagé.
- Refaire les essais tactiles et de reconnexion sur iOS et Android physiques avant publication. Le jeton de la dernière session est conservé dans le navigateur. Utiliser un profil privé à chaque joueur et uniquement une origine HTTPS de confiance.
- L’export Web utilise le moteur Godot 4.4.1 du dépôt. Si seul le paquet est remplacé avec --export-pack, actualiser la taille index.pck dans index.html.

### Reprise de la version Saphir

Au premier démarrage, avant la reprise des salons, le serveur copie les fichiers JSON des salons existants dans `DATA_DIR/avant-saphir-v1`, vérifie chaque copie et conserve le dossier lors des démarrages suivants. La copie contient des données de jeu privées. Elle reste sur le même volume et ne couvre donc pas la perte du volume. Pour une restauration, arrêter les écritures et conserver les fichiers actuels à part avant de récupérer les salons concernés. Une restauration des données anciennes ferait perdre les actions postérieures à la copie.

### Latence et fluidité

Le compteur en millisecondes mesure le délai entre l’envoi de la sonde de jeu et la lecture de la réponse par Godot, toutes les cinq secondes. Le navigateur et le temps entre deux images peuvent donc influer sur cette valeur. Le client conserve la dernière mesure brute et écarte les sondes d’avant un réveil de l’onglet.

Sur la table Club, après quatre images consécutives de plus de 50 ms ou en qualité faible, Godot mémorise le rendu du tapis et des sièges pendant les tours de mise. Les animations en cours se terminent avant de figer cette couche. Le chronomètre, les commandes et les messages restent indépendants. La mise en cache automatique dure jusqu’à la fermeture du client. L’historique complet est renvoyé à la connexion, aux changements de main ou de table, aux résultats et aux demandes de resynchronisation. Les anciens clients continuent de recevoir les états complets.

Pour mesurer le délai local avec dix sièges, lancer une instance de test avec un répertoire temporaire, une clé de test et `PORT=18177`. Dans un deuxième terminal à la racine, avec les mêmes variables `PORT` et `OWNER_KEY`, exécuter `python3 tests/web_latency.py` avec Chromium, Playwright et websockets. Le test relève les intervalles entre rafraîchissements du navigateur, les allers-retours WebSocket et le délai entre le toucher du bouton de réserve et la réponse du serveur. Aucun accès à Railway. Pour tester la couche mémorisée dans le client natif, utiliser `BET_CACHE=1` avec `tests/betting.gd`.
