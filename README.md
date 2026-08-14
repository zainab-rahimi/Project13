# PoC — Chat en ligne (service client)

Preuve de concept destinée à rassurer Leilani sur la faisabilité technique
de l'échange en temps réel avec le service client (*Business Requirements
V2* > « Contact du service client » > « Contact synchrone »).

## Périmètre

Ce PoC couvre **uniquement** le canal chat en direct. La messagerie
asynchrone (également dans les Business Requirements) est hors périmètre.
Aucune interface graphique soignée n'a été recherchée : l'objectif est de
démontrer que l'échange de messages en temps réel fonctionne, pas de
livrer un écran fini.

## ✅ Ce que ce PoC a validé — et ce qui reste à construire pour la production

Ce PoC a rempli son rôle : c'est lui qui a établi qu'un chat en direct
« maison » (WebSocket, sans dépendance à un fournisseur tiers) est
suffisamment simple à construire pour ne pas justifier une externalisation
à la Twilio — décision désormais actée dans l'Architecture Definition
Document (v1.2, §5.3, §6), après que l'appel vidéo a été retiré du
périmètre. Le principe technique de ce PoC (serveur WebSocket, diffusion
des messages en temps réel) **est** l'approche de production, pas une
alternative à elle.

Cela dit, ce code reste un prototype, pas l'implémentation de production.
Écarts encore ouverts, à ne pas perdre de vue :

- **Langage/stack** : Java ici, contre NestJS/Node.js pour l'API de
  production (§5.3 de l'AD Document) — choisi uniquement pour la rapidité
  d'écriture de ce PoC.
- **Pas de fan-out multi-instance** : ce serveur diffuse les messages en
  mémoire, à l'intérieur d'un seul processus. En production, le Module
  Support tourne sur plusieurs conteneurs ECS Fargate derrière un load
  balancer ; sans le composant Redis Pub/Sub prévu dans l'AD Document
  (Fig. 5.3), deux clients connectés à des instances différentes ne se
  verraient jamais. Ce PoC ne teste pas ce cas — un seul processus, donc
  un seul salon partagé par construction.
- **Pas d'authentification** : la connexion WebSocket de production doit
  être authentifiée par le même jeton JWT que le reste de l'API.
- **Pas de persistance** : l'historique vit en mémoire ici ; en
  production il est écrit dans les tables `conversations` / `messages`
  (schéma relationnel, `database/schema.sql`).

Ce code n'est donc pas destiné à être déployé tel quel — c'est la preuve
que l'approche fonctionne, pas le point de départ du code de production.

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

## Ce que ce PoC ne fait pas (volontairement)

- Pas d'authentification, pas de gestion de plusieurs salons/conversations.
- Pas de fan-out multi-instance (Redis Pub/Sub) — voir la section ci-dessus.
- Pas de persistance au-delà du redémarrage du process.
- Pas de messagerie asynchrone (canal distinct, hors périmètre de ce PoC).
- Pas d'interface soignée.
