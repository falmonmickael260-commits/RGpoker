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

## 9 — Qualification locale partielle
- server/server.js contrôle les sièges, cartes et capitaux des sauvegardes. Une partie incohérente reste sur disque sans être chargée. La restauration applique la règle de reprise en cas de perte de l’hôte pendant une pause manuelle. server/recovery.test.js vérifie une restauration hors ligne, l’échéance, le maintien d’un fichier invalide, /ready et la diffusion différée. server/multi-network.test.js joue une finale à partir de deux tables WebSocket et relance le salon.
- client/main.gd, server/web/index.pck et index.html. Nouvelle table verticale sur téléphone étroit, tampon entrant porté à 2 Mio après une perte de messages lors de déconnexions groupées. Paquet Web exporté avec Godot 4.4.1 sur le moteur Web existant. README mis à jour.
- Suite Node complète exécutée localement, 35 succès sur 35. Godot 4.4.1 sans affichage, tests/betting.gd en trois tailles et tests/tournament.gd à dix places jusqu’à la revanche réussis. Le test vérifie les curseurs et les boutons séparément. Ces derniers essais ont le son désactivé. Les avertissements de fermeture des essais audio précédents restent à examiner.
- Chromium et Playwright, tests/responsive.py avec dix joueurs, changements de dimensions, relance tactile et conservation des 200 000 jetons. Résultat OK sans erreur de script ni perte de paquet détectée au second passage. tests/web_recovery.py réussi en bureau et mobile émulé après correction de la synchronisation du test avec l’enregistrement de la session.
- Dernier passage local de node load.js, une relance par table puis déconnexion simultanée des joueurs à tapis. Les durées incluent le lancement du tournoi, une action à chaque table et la réception des confirmations. Les octets comptent les messages applicatifs reçus depuis la reconnexion. La machine exécutait aussi des tests Chromium.

| Connexions | Durée en ms | Messages | Octets |
|---:|---:|---:|---:|
|10|51|192|360 298|
|25|77|158|687 747|
|50|196|332|2 114 185|
|100|715|1 384|14 850 195|

## Limites avant publication
Cette branche est en validation. Aucun changement de production. Les seuils de charge restent à établir sur une infrastructure comparable à Railway, avec des tournois simultanés et des mesures CPU, mémoire et latence sur la durée. Les résultats locaux varient et ne constituent pas une garantie. Les limites par IP sont actives. Les tests de charge restaurent des sessions préparées et ne mesurent pas une arrivée simultanée de 100 inscriptions depuis une adresse unique.

La table verticale ne couvre pas tous les menus. Aucune validation sur téléphone physique, sur bascule radio ou à 60 images par seconde. La procédure de restauration a été exercée sur des fichiers de test uniquement.

Il reste notamment à traiter les saisons et les récompenses par rang, l’historique consultable au-delà des douze mains, la modération avancée et la qualification de sécurité. Les essais ne couvrent pas chaque bouton, toutes les pré-actions ni l’ensemble des écrans d’administration. Les modes multitable attendent la fin des mains en parallèle, ce qui peut ralentir la cadence. Le code à quatre chiffres permet de regarder si l’hôte active la diffusion. Aucun contrôle individuel des invités spectateurs. Le jeton de navigateur est sensible.

## Suite des phases 4, 6 et 7
- server/options.js, tournament.js, profiles.js et server.js, client/main.gd, tests/options.gd et Dockerfile. Huit formats, recaves, add-on, entrée tardive, primes virtuelles, bilan par navigateur, classement et badges. Musique Minuit jazz, réactions, Rabbit Hunt et révélation volontaire. Les profils concernent les tournois terminés enregistrés par cette version. Le test Godot des huit formats a réussi.
- client/arena.tscn, arena.gd, club_art.gd, main.gd, shaders, textures, polices et export Web. Accueil et table Club, table Croupière conservée, quatre couleurs en option, mises devant les sièges et effets de distribution et de gains. Départ synchronisé de trois secondes demandé par Godot, testé sur Sit & Go dans server/options-network.test.js.
- Suite Node locale 41/41, dont les tests de tournoi, les options et la restauration. Godot 4.4.1 sans affichage, test de mise et reconnexion aux trois formats, puis test à dix joueurs jusqu’à la revanche réussis. Aucune intervention sur Railway.

## Interface Saphir et contrôle des règles

Le changement de couleur et de disposition porte sur le client et l’export Web. Aucun changement de logique du serveur dans cette passe.

- `client/main.gd` et `client/club_art.gd` intègrent le salon, les portraits, le décompte circulaire, les commandes de mise et le nouveau curseur. Les préférences précédentes restent dans le fichier de configuration. Le choix du tapis est désormais enregistré dans `club_felt`.
- `client/arena.gd`, `arena.gdshader`, `stock.gdshader`, `finish.gdshader` et `portrait.gdshader` gèrent le tapis bleu, les emplacements des paris, les sièges autour de la table verticale, les cartes et leurs reflets. Le paquet Web et la taille déclarée dans `server/web/index.html` ont été mis à jour.
- Contrôle direct du moteur Node en duel. Capital de 20 000 jetons par joueur, petite blinde de 10 et grosse blinde de 20, niveau suivant à 20/40 après quatre minutes, réflexion de 30 secondes et réserve de 30 secondes. Abandon automatique si une mise reste à suivre à l’expiration. Recaves, add-on et inscription tardive désactivés dans les options initiales. L’ancien dépôt utilisait 10 000 jetons et sept minutes. Les sauvegardes sans durée de niveau continuent sur sept minutes.
- Exécution locale des tests Godot de configuration des huit formats, mises et reconnexion aux trois formats d’écran, tournoi à dix jusqu’à la revanche. Dans l’export Web, une partie à six joueurs locaux a atteint l’abattage après les quatre tours de mises. Les mesures de latence affichées pendant les captures incluent le coût du rendu logiciel et de l’automatisation. Elles ne mesurent pas la latence de Railway.
- `tests/responsive.py` dans Chromium avec dix joueurs, contrôle de couleur sur 667×375, 1024×768, 1280×720, 390×844 et 844×390, activation de la réserve, tapis tactile, déroulement des rues et conservation de 200 000 jetons. Un passage a dépassé le délai de 32 secondes du banc de test après la relance. La dernière exécution complète a réussi avec un délai de vérification de 75 secondes pour les neuf réponses et le résultat. Les délais réels de jeu restent inchangés. Validation sur appareils physiques encore nécessaire.

## Animation de la donne et des jetons

- `client/table_motion.gd` conserve le moment de départ de chaque mouvement pendant les reconstructions de la table. Le bouton et les sièges participants déterminent les deux passages. Un retour en cours de partie présente directement l’état serveur. Un premier enregistrement a révélé que les indices numériques décodés depuis JSON ne retrouvaient pas les clés entières du dictionnaire. La conversion explicite du siège corrige la donne. Les sons existants sont synchronisés avec les mouvements.
- `client/arena.gd`, `client/main.gd`, `client/club_art.gd` et `client/chips.gd` affichent le paquet, les dos, les retournements, les piles de jetons, la collecte et les gains annoncés par le serveur. Les dénominations sont une représentation visuelle bornée. Aucun débit, tirage ou résultat côté client. Le serveur et les règles restent inchangés. Paquet Web réexporté et taille actualisée.
- `tests/table_motion.gd` exécuté avec Godot 4.4.1 à pas fixe, sans affichage. Ordre, sièges éliminés, duel, retournement, clics traversants, reconstruction, reconnexion, dernière mise avant le flop, partage, nettoyage et graphismes faibles vérifiés. `tests/betting.gd` réussi en 1600×900, 844×390 et 390×844, y compris double clic, confirmation perdue et reconnexion. `tests/tournament.gd` réussi avec dix joueurs jusqu’à la revanche.
- Vidéo réalisée sous Godot en rejouant uniquement les états reçus par un siège lors d’une main à six joueurs sur serveur local. Temps entre les décisions raccourci pour la vidéo, indicateur de connexion remplacé par Replay. La cadence de capture à pas fixe ne mesure pas les performances sur téléphone. Les mêmes états ont été rejoués avec la table Croupière sans affichage sur les trois formats.
- `tests/responsive.py` réussi sur l’export Web local avec neuf invités simulés et l’hôte. Vérification du tapis sur cinq tailles, réserve, tapis tactile, quatre tours et conservation des 200 000 jetons. Contrôle visuel des mises devant les dix sièges en 390×844 et 844×390. Pas de test sur téléphone physique ni de déploiement.

## Dix joueurs maximum par table

- `server/options.js`, `engine.js`, `server.js` et `tournament.js` centralisent la limite et la vérifient à la distribution, en reprise et au regroupement. `client/main.gd` et l’export Web distinguent places et inscriptions.
- 43 tests Node réussis. Dans `server/tournament.test.js`, vérification des répartitions pour 10, 11, 20, 21 et 100 inscrits et d'une entrée tardive suivie d'une fusion à dix après restauration. Les huit formats passent dans `tests/options.gd`. Ces vérifications locales ne mesurent pas la charge en production.

## Préparation de la mise en ligne depuis e9da1d5

- Comparaison du commit Railway avec la branche principale. Dans `server/server.js`, `engine.js` et `client/main.gd`, maintien des quatre minutes pour les anciennes parties sans durée enregistrée, conservation des durées explicites, nettoyage de l’ancienne pause de déconnexion et des compteurs réseau, récupération après réponse de mise perdue. Seuls les invités non prêts peuvent être retirés. L’état du verrou reste inchangé. Export Web reconstruit.
- Sauvegarde privée unique des salons avant reprise sur le volume existant. Le forfait Railway ne permet pas de lancer une sauvegarde manuelle séparée. Exécution locale avec le moteur e9da1d5, une main à deux joueurs et deux redémarrages. Copie identique, jetons, cartes et échéance conservés.
- `engine.test.js`, `network.test.js`, `recovery.test.js` actualisés. Le premier passage signalait une attente de sept minutes héritée de main. Le test vérifie maintenant les quatre minutes de production et le respect de sept minutes explicitement enregistrées. Dernière suite Node complète réussie, 43 tests. Godot 4.4.1, options et mises avec reconnexion réussies. `tests/web_recovery.py` réussi dans Chromium sur ordinateur et mobile émulé. Pas de téléphone physique.

## Variantes de Hold’em

- `server/options.js`, `engine.js`, `tournament.js` et `public.js` séparent la variante des huit formats de tournoi. Le serveur fixe le plafond Pot Limit, impose les décisions de Tapis ou Fold et collecte les antes de Bomb Pot. En Mix, le numéro de main détermine la rotation commune à toutes les tables. Les salons existants gardent le No Limit. Aucun changement de monnaie, de capacité ou de durée par défaut.
- `client/main.gd`, `arena.gd`, `table_motion.gd` et export Web. Choix de la variante dans Format, description, rappel à la table et dans l’historique, raccourcis adaptés, donne et collecte des antes. Instructions dans README et REGLES.
- `server/variants.test.js`, `options-network.test.js` et suite Node complète exécutés, 50 succès sur 50. Simulations locales supplémentaires avec 100 joueurs en Bounty pour chacune des quatre variantes, contrôle des sièges et des 2 000 000 de jetons jusqu’à la finale. Les simulations utilisent le moteur en mémoire, sans mesurer la capacité de production.
- Godot 4.4.1, `tests/options.gd`, `tests/betting.gd` et `tests/table_motion.gd`. Choix des variantes, tapis sur les trois dispositions et vérification des mises et reconnexions en Pot Limit, Bomb Pot, Mix et No Limit. Le septième lancement du banc de test a atteint le plafond de créations par minute. Contrôle No Limit répété avec succès sur une autre instance locale sans changer le plafond.
- Export Web local testé dans Chromium avec neuf invités simulés et l’hôte. Choix de Bomb Pot, flop immédiat à 200 jetons, vues 390×844 et 1280×720. Pas de téléphone physique ni de déploiement de ces variantes.

## Latence en partie

- `client/main.gd`, `arena.gd`, `club_art.gd` et `table_motion.gd`. Mesure au départ de la sonde, lecture au début du traitement des paquets. Pas de plafonnement ni de moyenne masquant les pics. Réutilisation du dessin des dos et mise en cache adaptative de la table Club après les mouvements. La réserve, le chronomètre et les boutons restent sur la couche interactive. Export Web reconstruit avec Godot 4.4.1.
- `server/server.js`. Le nouveau client peut réutiliser l’historique déjà reçu pendant les mises de la même main. Le serveur retransmet un état complet en reprise et en cas de resynchronisation. Les résultats, le changement de table et les révélations volontaires gardent leur historique. Aucun changement de règle, d’autorité ou d’écriture des sauvegardes.
- `server/history-network.test.js`. Sur le jeu de test de douze mains de 18 actions, 1 742 octets à la mise et 11 331 pour l’état intégral du même siège. Compatibilité ancien client, reprise et confidentialité vérifiées. Suite Node complète, 51 succès sur 51.
- `tests/betting.gd` avec la mise en cache activée sur ordinateur, paysage compact et portrait. Horloge active, double appui, réponse perdue et reconnexion vérifiés. `tests/tournament.gd`, `tests/table_motion.gd` et `tests/responsive.py` réussis, avec contrôle du tapis bleu en cinq tailles et des 200 000 jetons après la mise tactile.
- `tests/web_latency.py`, serveur local à dix sièges avec neuf clients simulés, Chromium 844×390 et SwiftShader. Deux passages avant puis deux après sur le même environnement. Intervalle médian entre rafraîchissements du navigateur de 266,3 et 312,6 ms avant, 100,6 et 88,2 ms après. Du début du toucher sur la réserve à la réception de la réponse WebSocket, 515,8 et 494,3 ms avant, 297,6 et 281,2 ms après. Les premières sondes après reprise restent hautes, 628,5 et 736 ms, les quatre autres sondes des deux essais entre 21,8 et 122,7 ms. Ces mesures brèves incluent l’ordonnancement du navigateur. Elles ne mesurent ni un téléphone physique ni la production.

## Son individuel à la table

- `client/main.gd` et `client/club_art.gd`. Haut-parleur dans la barre du jeu, état silencieux visible et panneau **Tournoi → Audio**. La coupure arrête les lecteurs en cours. Les bruitages, les alertes, l’ambiance et les vibrations ont des réglages locaux. Les anciennes préférences restent lisibles. Le navigateur conserve aussi les six choix dans `rgpoker-audio` pour un rechargement immédiat.
- `server/web/index.pck` et `server/web/index.html`. Export Web Godot 4.4.1 et taille du paquet actualisés. Aucune modification du serveur de jeu, du protocole ou des règles. Utilisation décrite dans `README.md` et `REGLES.md`.
- `tests/betting.gd` avec `BET_AUDIO=1` et répertoire personnel temporaire. Six passages locaux, Club avec cache et Croupière, chacun en 1600×900, 844×390 et 390×844. Lecture, coupure immédiate, alertes séparées, volume, piste, réglage de vibration, montant préparé, échéance du tour et reconnexion vérifiés. Double appui et resynchronisation également testés.
- `tests/tournament.gd` et `tests/table_motion.gd`. Tournoi local à dix jusqu’au classement et retour au salon, animations et commandes vérifiés dans Godot sans écran.
- Chromium en émulation tactile, dix sièges sur serveur local. Haut-parleur et onglet Audio testés en paysage et portrait, préférences après rechargement, absence de commande de jeu lors des réglages et réserve de temps opérationnelle. Reproduction avec `BET_AUDIO=1 python3 tests/web_latency.py` sur serveur local de test, même port et même clé propriétaire.
- Limites des essais. Contrôle de l’état des lecteurs Godot et de l’interface Web. Pas de test physique du haut-parleur ou des vibrations sur iPhone ou Android.

## Choix du mode par l’hôte avant le départ

- `client/main.gd` ouvre le sélecteur au premier accès de l’hôte au salon et à la revanche. Huit formats et cinq variantes sur un écran. Le bouton **Mode de jeu** permet de revoir ou d’annuler une modification. La validation envoie une seule demande de réglage en cas de changement et attend la réponse du serveur. Un changement de variante seul conserve le capital et les niveaux. Les invités consultent les options et les règles. Le compte à rebours rappelle le choix accepté.
- `server/web/index.pck` et `server/web/index.html` régénérés avec Godot 4.4.1. `README.md` et `REGLES.md` mis à jour. Aucun changement de protocole, de règles serveur ou de sauvegarde.
- `server/options-network.test.js` renforce les contrôles du lancement par l’hôte, de la remise à zéro des accords et du verrouillage des règles pendant le compte à rebours et en cours de jeu. Suite Node lancée dans `server`, 51 tests réussis.
- `tests/options.gd` exécuté avec un hôte et un invité dans Godot, en 844×390 et 1600×900. Vérification du choix, de sa validation, de l’annulation, des deux rôles et du capital personnalisé. Arrêt explicite du lecteur audio du second client de test après un avertissement à la fermeture. Les deux nouveaux passages se sont terminés sans avertissement. `tests/betting.gd` exécuté en Bomb Pot compact avec réglages audio et reconnexion. `tests/tournament.gd` exécuté jusqu’au retour au sélecteur après une finale à dix joueurs.
- Export Web essayé dans Chromium avec un scénario tactile local spécifique. Turbo et Bomb Pot, validation, réouverture et annulation, neuf invités simulés puis distribution du flop avec 200 jetons au pot. Captures du salon et du sélecteur en 844×390. Pas de téléphone physique testé. Parcours de `tests/responsive.py` et `tests/duel.py` adaptés au nouvel écran, sans relancer ces deux scripts complets.

## Interface Saphir du salon et des modes

- `client/main.gd`, `client/salon.gd`, `client/salon_icon.gd` et `client/salon.gdshader`. Sélection illustrée des huit formats, variante, récapitulatif du capital et des niveaux. Salon avec invitation à copier, couronne, état de chaque joueur et progression globale. Mise en page portrait du salon, de la gestion, des options, du profil et de la conversation. Conservation des portraits, des règles, des permissions et des commandes réseau. Documentation dans `README.md`.
- `tests/options.gd` avec deux clients Godot et un serveur local en 390×844, 844×390 et 1600×900. Validation des choix, consultation par l’invité, annulation et options. `tests/betting.gd` en Bomb Pot compact avec son et reconnexion. `tests/tournament.gd` à dix sièges jusqu’à la revanche. Ces parcours ont abouti.
- `tests/lobby_layout.gd` sous Godot 4.4.1 sans écran. 52 configurations sur cinq dimensions de 320×568 à 1600×900. Contrôle des limites des boutons et libellés de premier niveau, des intersections entre boutons et de la pagination. Les listes de 1 à 100 inscrits sont des données de test locales. Cet essai ne mesure pas la capacité réseau.
- `server/web/index.pck` et `server/web/index.html`. Export Web local essayé dans Chromium avec neuf invités simulés. Sélection Turbo et Bomb Pot, rotation, consultation des options et du chat, lancement à dix et flop à 200 jetons. Dernier ajustement de largeur des badges du profil vérifié par le test de disposition puis réexporté. Les coordonnées de `tests/duel.py` et `tests/responsive.py` ont été ajustées, sans exécution intégrale de ces deux scripts. Les essais tactiles sont émulés et ne couvrent pas les claviers physiques ou virtuels sur appareils réels.
