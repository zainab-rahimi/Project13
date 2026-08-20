-- ============================================================
-- Your Car Your Way — Database Schema (PostgreSQL 13+)
-- Dérivé du modèle de domaine DDD — voir Architecture Definition
-- Document §5.1 (vue métier) et §5.2 (vue de données).
-- Version 1.2 — 2026-08-14
-- ============================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;  -- gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS citext;    -- e-mail insensible à la casse

-- ------------------------------------------------------------
-- Types énumérés
-- ------------------------------------------------------------
CREATE TYPE vehicle_status      AS ENUM ('available', 'rented', 'maintenance', 'decommissioned');
CREATE TYPE reservation_status  AS ENUM ('pending', 'confirmed', 'in_progress', 'completed', 'cancelled');
CREATE TYPE payment_type        AS ENUM ('charge', 'refund');
CREATE TYPE payment_status      AS ENUM ('pending', 'succeeded', 'failed');
CREATE TYPE conversation_channel AS ENUM ('chat', 'async_message');
CREATE TYPE conversation_status  AS ENUM ('open', 'closed');
CREATE TYPE message_sender_type  AS ENUM ('client', 'advisor');

-- ------------------------------------------------------------
-- Bounded Context : Catalogue (flotte)
-- ------------------------------------------------------------

-- Value Object CategorieVehicule (norme ACRISS — https://www.acriss.org/car-codes/)
CREATE TABLE vehicle_categories (
    acriss_code  CHAR(4)      PRIMARY KEY CHECK (acriss_code ~ '^[A-Z]{4}$'),
    label        TEXT         NOT NULL,
    daily_rate   NUMERIC(8,2) NOT NULL CHECK (daily_rate >= 0)
);

-- Aggregate Root Agence
CREATE TABLE agencies (
    id                   UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name                 TEXT        NOT NULL,
    address_street       TEXT        NOT NULL,
    address_city         TEXT        NOT NULL,
    address_postal_code  TEXT        NOT NULL,
    address_country      CHAR(2)     NOT NULL,   -- ISO 3166-1 alpha-2
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Aggregate Root Vehicule
-- Jamais supprimé : on bascule le statut à 'decommissioned' pour préserver
-- l'intégrité référentielle des réservations historiques.
CREATE TABLE vehicles (
    id                   UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
    registration_number  TEXT           NOT NULL UNIQUE,
    category_code        CHAR(4)        NOT NULL REFERENCES vehicle_categories(acriss_code),
    agency_id            UUID           NOT NULL REFERENCES agencies(id) ON DELETE RESTRICT,
    status               vehicle_status NOT NULL DEFAULT 'available',
    created_at           TIMESTAMPTZ    NOT NULL DEFAULT now()
);

CREATE INDEX idx_vehicles_agency   ON vehicles(agency_id);
CREATE INDEX idx_vehicles_category ON vehicles(category_code);

-- ------------------------------------------------------------
-- Bounded Context : Identité & Accès
-- ------------------------------------------------------------

-- Aggregate Root Utilisateur
-- deleted_at : la suppression de compte (Business Requirements) est
-- implémentée comme une anonymisation (RGPD) plutôt qu'un hard delete,
-- pour ne pas casser l'intégrité référentielle des réservations passées.
CREATE TABLE users (
    id                   UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    first_name           TEXT        NOT NULL,
    last_name            TEXT        NOT NULL,
    birth_date           DATE        NOT NULL,
    email                CITEXT      NOT NULL UNIQUE,  -- Value Object Email
    password_hash        TEXT        NOT NULL,
    address_street       TEXT,
    address_city         TEXT,
    address_postal_code  TEXT,
    address_country      CHAR(2),                       -- ISO 3166-1 alpha-2
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at           TIMESTAMPTZ
);
-- NB : âge minimum de location non encore validé par la direction
-- (voir [Hypothèse] dans Business Requirements V2, section "Exigences
-- particulières") — à appliquer côté application une fois confirmé,
-- car le seuil peut varier par pays.

-- ------------------------------------------------------------
-- Bounded Context : Réservation
-- ------------------------------------------------------------

-- Aggregate Root Reservation
CREATE TABLE reservations (
    id                UUID               PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id           UUID               NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    vehicle_id        UUID               NOT NULL REFERENCES vehicles(id) ON DELETE RESTRICT,
    pickup_agency_id  UUID               NOT NULL REFERENCES agencies(id) ON DELETE RESTRICT,
    return_agency_id  UUID               NOT NULL REFERENCES agencies(id) ON DELETE RESTRICT,
    start_date        TIMESTAMPTZ        NOT NULL,
    end_date          TIMESTAMPTZ        NOT NULL,
    status            reservation_status NOT NULL DEFAULT 'pending',
    -- Value Object Montant : figé au moment de la réservation, jamais
    -- recalculé depuis vehicle_categories.daily_rate (voir Architecture
    -- Definition Document §5.2, encart "Normalisation").
    total_price       NUMERIC(8,2)       NOT NULL CHECK (total_price >= 0),
    currency          CHAR(3)            NOT NULL CHECK (currency ~ '^[A-Z]{3}$'), -- ISO 4217
    created_at        TIMESTAMPTZ        NOT NULL DEFAULT now(),
    CONSTRAINT chk_reservations_period CHECK (end_date > start_date)
);

CREATE INDEX idx_reservations_user   ON reservations(user_id);
CREATE INDEX idx_reservations_vehicle ON reservations(vehicle_id);
CREATE INDEX idx_reservations_period ON reservations(start_date, end_date);

-- ------------------------------------------------------------
-- Bounded Context : Paiement
-- ------------------------------------------------------------

-- Aggregate Root Paiement
-- Une réservation a 0..N paiements : une charge initiale, et le cas
-- échéant un remboursement distinct (politique de remboursement
-- partiel à 25 % — Business Requirements V2, "Exigences particulières").
-- Aucune donnée bancaire stockée : uniquement la référence Stripe.
CREATE TABLE payments (
    id                        UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id            UUID           NOT NULL REFERENCES reservations(id) ON DELETE RESTRICT,
    type                      payment_type   NOT NULL,
    amount                    NUMERIC(8,2)   NOT NULL CHECK (amount >= 0), -- Value Object Montant
    currency                  CHAR(3)        NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    status                    payment_status NOT NULL DEFAULT 'pending',
    stripe_payment_intent_id  TEXT,
    created_at                TIMESTAMPTZ    NOT NULL DEFAULT now()
);
-- Règle d'intégrité applicative : payments.currency doit toujours
-- correspondre à reservations.currency (à vérifier côté API).

CREATE INDEX idx_payments_reservation ON payments(reservation_id);

-- ------------------------------------------------------------
-- Bounded Context : Support (contact du service client)
-- ------------------------------------------------------------

-- Aggregate Root Conversation
-- Couvre les deux canaux des Business Requirements V2 ("Contact du
-- service client") : chat en direct, messagerie asynchrone. Le chat est
-- géré en interne (WebSocket, voir Architecture Definition Document
-- §5.3) : cette table est le système de vérité unique, sans référence
-- à un fournisseur tiers.
CREATE TABLE conversations (
    id                        UUID                 PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                   UUID                 NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    channel                   conversation_channel NOT NULL,
    status                    conversation_status  NOT NULL DEFAULT 'open',
    -- Référence vers l'identité du conseiller côté annuaire agence,
    -- hors périmètre de ce schéma (voir Business Requirements, "Périmètre").
    advisor_reference         TEXT,
    opened_at                 TIMESTAMPTZ          NOT NULL DEFAULT now(),
    closed_at                 TIMESTAMPTZ
);

CREATE INDEX idx_conversations_user ON conversations(user_id);

-- Entity Message (non-root, interne à l'agrégat Conversation)
CREATE TABLE messages (
    id               UUID                 PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id  UUID                 NOT NULL REFERENCES conversations(id) ON DELETE RESTRICT,
    sender_type      message_sender_type  NOT NULL,
    content          TEXT                 NOT NULL,
    sent_at          TIMESTAMPTZ          NOT NULL DEFAULT now(),
    read_at          TIMESTAMPTZ
);
-- Notification déclenchée (Module Notifications) lorsqu'un message
-- sender_type = 'advisor' est inséré sur une conversation de canal
-- 'async_message' (Business Requirements V2, "Contact asynchrone").

CREATE INDEX idx_messages_conversation ON messages(conversation_id);
