package com.yourcaryourway.poc.chat;

import com.google.gson.Gson;
import com.google.gson.JsonSyntaxException;
import org.java_websocket.WebSocket;
import org.java_websocket.handshake.ClientHandshake;
import org.java_websocket.server.WebSocketServer;

import java.net.InetSocketAddress;

/**
 * Endpoint 1/2 : ws://localhost:8887/chat
 *
 * Diffuse chaque message reçu à tous les clients connectés (canal "chat"
 * de Business Requirements V2 > "Contact du service client" >
 * "Contact synchrone"). Un seul salon, pas d'authentification : voir
 * README.md du repo pour le périmètre exact de ce PoC.
 */
public class ChatWebSocketServer extends WebSocketServer {

    private static final String PATH = "/chat";

    private final Gson gson = new Gson();
    private final MessageStore store;

    public ChatWebSocketServer(int port, MessageStore store) {
        super(new InetSocketAddress(port));
        this.store = store;
    }

    @Override
    public void onOpen(WebSocket conn, ClientHandshake handshake) {
        if (!PATH.equals(handshake.getResourceDescriptor())) {
            conn.close(1008, "Unknown endpoint, expected " + PATH);
            return;
        }
        System.out.println("[chat] client connected: " + conn.getRemoteSocketAddress());
    }

    @Override
    public void onMessage(WebSocket conn, String rawMessage) {
        try {
            IncomingMessage incoming = gson.fromJson(rawMessage, IncomingMessage.class);
            if (incoming == null) {
                conn.send(errorJson("Expected JSON: {\"sender\": \"...\", \"content\": \"...\"}"));
                return;
            }
            ChatMessage stored = store.add(incoming.sender, incoming.content);
            broadcast(gson.toJson(stored));
        } catch (JsonSyntaxException e) {
            conn.send(errorJson("Invalid JSON payload"));
        } catch (IllegalArgumentException e) {
            conn.send(errorJson(e.getMessage()));
        }
    }

    @Override
    public void onClose(WebSocket conn, int code, String reason, boolean remote) {
        System.out.println("[chat] client disconnected: " + conn.getRemoteSocketAddress());
    }

    @Override
    public void onError(WebSocket conn, Exception ex) {
        System.err.println("[chat] error: " + ex.getMessage());
    }

    @Override
    public void onStart() {
        System.out.println("[chat] WebSocket endpoint ready on ws://localhost:" + getPort() + PATH);
    }

    private String errorJson(String message) {
        return gson.toJson(new ErrorPayload(message));
    }

    /** Forme attendue d'un message entrant. */
    private static class IncomingMessage {
        String sender;
        String content;
    }

    private static class ErrorPayload {
        final String error;

        ErrorPayload(String error) {
            this.error = error;
        }
    }
}
