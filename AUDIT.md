# RGpoker • suivi de la refonte

## 1 — État initial 926416b
Sauvegarde Git complète vérifiée par git bundle verify dans /workspace/original.bundle. Aucun accès aux données Railway. Analyse statique des sources principales et des scénarios existants, sans certification exhaustive des exports binaires, des appareils ni de la production. npm test initial, 23 succès sur 23 avec ws installé depuis le paquet local.

- server/engine.js possède déjà mélange crypto, tours séquencés, contrôle de relance, pots par contribution, classement et pause manuelle. Capital initial 10 000, niveaux de sept minutes. Vérifier les égalités, délais et transitions avec les nouveaux paramètres.
- server/server.js associe session hachée et siège, masque paquet et mains, remplace la connexion précédente et écrit un JSON atomique par salon. Une déconnexion totale suspend les délais et expose le fichier à une suppression après 24 h. Les écritures synchrones et les diffusions complètes sont à mesurer.
- server/equity.js échantillonne le préflop et répartit les égalités. Une énumération exhaustive synchrone bloquerait les autres tables.
- client/main.gd pilote l’interface, la reconnexion, les skins, le profil local, les effets et la resynchronisation. Deux jeux de contrôles, quatre raccourcis. client/chips.gd et felt.gdshader complètent la table. Tester le tactile et les changements de format sur matériel.
- Un seul tableau de sièges par salon, limité à dix. Les indices servent aussi à la confidentialité, au chat et aux résultats. Séparer identité et siège avant tout transfert. Historique limité à douze résumés. Absence de registre global de profils.
- Dockerfile sert server/web précompilé. Toute livraison client exige un nouvel export compatible. /health et le volume /data existent déjà. Tests Node, scripts Godot et navigateur disponibles. Aucun déploiement.

## 2 — Moteur et déconnexions
server/engine.js, server/server.js, client/main.gd, README et tests associés. Nouveaux salons à 20 000 et 4 minutes, anciens paramètres préservés. Les délais continuent sans connexion. Archivage au lieu de la suppression des salons fermés. 24 tests Node réussis dont reprise serveur, double clic, confidentialité, niveaux et pots. Bascule radio réelle non testée.

## 3 — Réseau
server/server.js, server/network.test.js et client/main.gd. Identifiant tournoi + séquence vérifié, confirmation privée persistée, compatibilité anciens clients. Protection des codes de salons inactifs, refus structurés, contrôle de saturation, /ready distinct de /health. 24 tests Node réussis. Écritures synchrones encore présentes.

## 4 — Interface, première passe
client/main.gd et client/felt.gdshader. Éclairage du feutre, zone sûre mobile native, six raccourcis dans les deux dispositions. tests/betting.gd exécuté avec Godot 4.4.1 en 1600×900 et 844×390, double clic, resynchronisation et reconnexion réussis. Ressources signalées à la sortie du processus. Rendu, FPS, appareils et animations supplémentaires non validés.

## 5 — Décisions et probabilités
client/main.gd, server/engine.js, equity.js, server.js et engine.test.js. Durées configurables, réserve individuelle avec reliquat, pré-actions locales invalidées au changement de rue ou de prix pour un suivi précis. Énumération des tableaux publics, victoire et égalité séparées. 26 tests Node réussis. Deux calculs préflop simultanés maximum, valeur omise si indisponible avant le flop. Aucun calcul des chances par pot secondaire. Pré-actions à vérifier sur appareil.

## 6 — Multitable classique
server/tournament.js, server/server.js, server/engine.js, Dockerfile, client/main.gd. Tables de 4, 6, 8 ou 10 places, affectation aléatoire, identités stables, transferts synchronisés en fin de main, fusion, classement paginé, pause globale de l’hôte. Le dernier jeton de session Web persiste aussi dans le stockage local du navigateur pour la fermeture complète. Attention aux appareils partagés.

30 tests Node réussis, dont quatre tournois simulés à 10, 25, 50, 100 joueurs. server/load.js mesure séparément les WebSockets locaux sur sessions préparées et un tour de mises suivi de déconnexions. Avant regroupement des notifications, 100 clients ont reçu 170 732 827 octets, puis 8 587 335 octets après optimisation. Durées locales du lancement à la première action par table confirmée de 51, 77, 105 et 190 ms. Ni test d’endurance ni capacité Railway garantie. Les tables attendent la plus lente entre deux mains. Les variantes, inscriptions tardives et recaves restent à faire.

## 7 — Historique et statistiques de tournoi
server/engine.js, server/server.js, server/engine.test.js, client/main.gd. VPIP, PFR, opportunités de 3-bet et tapis gagnés. Archives par main sous DATA_DIR/history, chronologie animée dans Mains, montants, remboursements et cartes légalement révélées. 31 tests Node réussis dont historique sans cartes couchées. Les 12 dernières mains de la composition actuelle sont consultables depuis la table. Pas encore de profil global, saisons, badges ou graphique intertournois.

## 8 — Organisation et spectateurs
server/public.js, server/server.js, server/engine.test.js, client/main.gd, Dockerfile. Diffusion fermée par défaut, activable par l’hôte pour les détenteurs du code, délai 0, 15 ou 30 secondes. Projection explicite sans cartes de poche. Table sélectionnable, surveillance, annonces, resynchronisation, journal administratif borné et export JSON au résultat. 32 tests Node réussis dont vérification de la projection. Pas de bannissement durable, journal des erreurs dans l’interface ou détection comportementale avancée. Surveillance limitée lorsque l’hôte est éliminé en multitable.
