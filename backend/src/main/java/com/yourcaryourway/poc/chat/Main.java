package com.yourcaryourway.poc.chat;

/**
 * PoC "chat en ligne" — Your Car Your Way App.
 *
 * Objectif unique : démontrer la faisabilité technique d'un échange en
 * temps réel avec le service client (Business Requirements V2 > "Contact
 * du service client"). Deux endpoints, sans authentification :
 *
 *   1. WebSocket ws://localhost:8887/chat      — envoi / réception en direct
 *   2. HTTP      http://localhost:8080/history — historique du salon
 *
 * Voir README.md à la racine du repo pour le périmètre exact de ce PoC :
 * ce serveur a validé l'approche retenue en production (chat en interne,
 * Architecture Definition Document v1.2, §5.3), mais reste un prototype
 * (pas d'authentification, pas de fan-out Redis multi-instance, pas de
 * persistance au-delà du process).
 */
public class Main {

    private static final int WEBSOCKET_PORT = 8887;
    private static final int HTTP_PORT = 8080;

    public static void main(String[] args) throws Exception {
        MessageStore store = new MessageStore();

        ChatWebSocketServer chatServer = new ChatWebSocketServer(WEBSOCKET_PORT, store);
        chatServer.start();

        new HistoryHttpServer().start(HTTP_PORT, store);

        System.out.println("PoC chat backend is running. Press Ctrl+C to stop.");
    }
}
