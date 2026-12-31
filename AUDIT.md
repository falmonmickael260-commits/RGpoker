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
