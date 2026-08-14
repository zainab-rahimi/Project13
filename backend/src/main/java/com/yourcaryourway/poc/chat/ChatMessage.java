package com.yourcaryourway.poc.chat;

import java.time.Instant;
import java.util.UUID;

/**
 * Un message échangé dans le salon de démonstration.
 * PoC uniquement : pas d'équivalent direct avec la table {@code messages}
 * du schéma de production (database/schema.sql), volontairement plus
 * simple ici (pas de conversation_id, pas de statut lu/non lu).
 */
public class ChatMessage {

    private final String id;
    private final String sender;
    private final String content;
    private final String sentAt;

    public ChatMessage(String sender, String content) {
        this.id = UUID.randomUUID().toString();
        this.sender = sender;
        this.content = content;
        this.sentAt = Instant.now().toString();
    }

    public String getId() {
        return id;
    }

    public String getSender() {
        return sender;
    }

    public String getContent() {
        return content;
    }

    public String getSentAt() {
        return sentAt;
    }
}
