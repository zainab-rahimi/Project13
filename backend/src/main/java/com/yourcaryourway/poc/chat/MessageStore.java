package com.yourcaryourway.poc.chat;

import java.util.Collections;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * Historique en mémoire du salon de démonstration.
 *
 * PoC uniquement : aucune persistance, un seul salon partagé par tous les
 * clients connectés. En production, ce rôle est tenu par les tables
 * {@code conversations} / {@code messages} du schéma relationnel
 * (voir database/schema.sql et Architecture Definition Document, Fig. 5.2),
 * alimentées via les webhooks Twilio plutôt que par un serveur maison.
 */
public class MessageStore {

    private static final int MAX_CONTENT_LENGTH = 2000;

    private final List<ChatMessage> messages = new CopyOnWriteArrayList<>();

    /**
     * Ajoute un message après une validation minimale.
     *
     * @throws IllegalArgumentException si le contenu est vide
     */
    public ChatMessage add(String sender, String content) {
        String safeSender = (sender == null || sender.isBlank()) ? "Anonyme" : sender.trim();
        String trimmedContent = content == null ? "" : content.trim();

        if (trimmedContent.isEmpty()) {
            throw new IllegalArgumentException("Message content must not be empty");
        }
        if (trimmedContent.length() > MAX_CONTENT_LENGTH) {
            trimmedContent = trimmedContent.substring(0, MAX_CONTENT_LENGTH);
        }

        ChatMessage message = new ChatMessage(safeSender, trimmedContent);
        messages.add(message);
        return message;
    }

    public List<ChatMessage> all() {
        return Collections.unmodifiableList(messages);
    }
}
