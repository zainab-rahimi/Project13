# PoC — Chat en ligne (service client)

Preuve de concept destinée à rassurer Leilani sur la faisabilité technique
de l'échange en temps réel avec le service client (*Business Requirements
V2* > « Contact du service client » > « Contact synchrone »).

## Périmètre

Ce PoC couvre **uniquement** le canal chat. L'appel vidéo et la messagerie
asynchrone (également dans les Business Requirements) sont hors périmètre.
Aucune interface graphique soignée n'a été recherchée : l'objectif est de
démontrer que l'échange de messages en temps réel fonctionne, pas de
livrer un écran fini.

## ⚠️ Écart assumé avec l'Architecture Definition Document

L'Architecture Definition Document (v1.1, §5.3) délègue le chat et l'appel
vidéo à Twilio plutôt que de les développer en interne. **Ce PoC ne suit
pas cette décision** : il implémente un serveur WebSocket « maison » en
Java, sans authentification, pour vérifier rapidement et à moindre coût
que l'échange en temps réel est réalisable et compréhensible, avant
d'investir dans une intégration Twilio.

Ce n'est pas une proposition pour remplacer Twilio en production — c'est
un spike technique jetable, à ne pas déployer tel quel. La stack (Java
côté serveur) ne correspond pas non plus à la stack retenue pour l'API de
production (NestJS/Node.js) ; elle a été choisie uniquement pour la
rapidité d'écriture de ce PoC.

## Architecture du PoC

- **`backend/`** — Java, deux endpoints, sans sécurité :
  1. `ws://localhost:8887/chat` — WebSocket : diffuse chaque message reçu
     à tous les clients connectés au salon de démonstration unique.
  2. `http://localhost:8080/history` — HTTP GET : renvoie l'historique
     des messages de ce salon, au format JSON.
- **`frontend/`** — TypeScript compilé sans framework ni bundler : une
  page HTML, une manipulation DOM directe, un client `WebSocket` natif et
  un `fetch` pour l'historique.

Aucune base de données : l'historique vit en mémoire, le temps du
processus backend. En production, ce rôle est tenu par les tables
`conversations` / `messages` du schéma relationnel de l'Architecture
Definition Document (§5.2), alimentées via des webhooks Twilio plutôt que
par un serveur maison.

## Lancer le backend

Prérequis : JDK 17+, Maven.

```bash
cd backend
mvn package
java -jar target/chat-poc-backend-1.0.0-jar-with-dependencies.jar
```

Les deux endpoints démarrent dans le même processus (ports 8887 et 8080).

## Lancer le frontend

Prérequis : Node.js (uniquement pour compiler le TypeScript — aucune
dépendance au runtime dans le navigateur).

```bash
cd frontend
npm install
npm run build
```

Puis ouvrez `frontend/index.html` directement dans le navigateur — deux
onglets, un par identité (« Client » / « Conseiller ») — le backend doit
déjà tourner.

## Bonnes pratiques respectées malgré le périmètre volontairement réduit

- Contenu affiché via `textContent` côté frontend (pas d'injection HTML).
- Longueur de message limitée côté serveur (`MessageStore`).
- Responsabilités séparées : `ChatWebSocketServer`, `HistoryHttpServer` et
  `MessageStore` sont trois classes distinctes, chacune avec un seul rôle.
- Aucune donnée sensible manipulée (pas de mot de passe, pas de paiement).

## Ce que ce PoC ne fait pas (volontairement)

- Pas d'authentification, pas de gestion de plusieurs salons/conversations.
- Pas de persistance au-delà du redémarrage du process.
- Pas d'appel vidéo, pas de messagerie asynchrone.
- Pas d'interface soignée.
