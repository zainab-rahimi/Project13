# PoC — Chat en ligne (service client)

Preuve de concept destinée à rassurer sur la faisabilité technique
de l'échange en temps réel avec le service client (*Business Requirements
V2* > « Contact du service client » > « Contact synchrone »).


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
Definition Document (§5.2), alimentées directement par le Module Support
(pas de fournisseur tiers à intégrer).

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

## Ce que ce PoC ne fait pas

- Pas d'authentification, pas de gestion de plusieurs salons/conversations.
- Pas de persistance au-delà du redémarrage du process.
- Pas de messagerie asynchrone (canal distinct, hors périmètre de ce PoC).
- Pas d'interface soignée.
