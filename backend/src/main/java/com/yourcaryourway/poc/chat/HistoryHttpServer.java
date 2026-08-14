package com.yourcaryourway.poc.chat;

import com.google.gson.Gson;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;

/**
 * Endpoint 2/2 : GET http://localhost:8080/history
 *
 * Renvoie l'historique du salon de démonstration, au format JSON
 * (Business Requirements V2 > "Contact du service client" >
 * "Consulter l'historique de ses échanges"). CORS ouvert et pas
 * d'authentification : PoC uniquement, voir README.md.
 */
public class HistoryHttpServer {

    private final Gson gson = new Gson();

    public HttpServer start(int port, MessageStore store) throws IOException {
        HttpServer server = HttpServer.create(new InetSocketAddress(port), 0);
        server.createContext("/history", exchange -> {
            if (!"GET".equalsIgnoreCase(exchange.getRequestMethod())) {
                exchange.sendResponseHeaders(405, -1);
                exchange.close();
                return;
            }

            byte[] body = gson.toJson(store.all()).getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json; charset=utf-8");
            // CORS ouvert : simplifie le frontend statique du PoC, à ne jamais
            // reproduire tel quel en production.
            exchange.getResponseHeaders().add("Access-Control-Allow-Origin", "*");
            exchange.sendResponseHeaders(200, body.length);
            try (OutputStream responseBody = exchange.getResponseBody()) {
                responseBody.write(body);
            }
        });
        server.start();
        System.out.println("[history] HTTP endpoint ready on http://localhost:" + port + "/history");
        return server;
    }
}
