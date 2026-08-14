// PoC — chat en ligne. TypeScript brut, sans framework et sans bundler
// (juste `tsc`, voir README.md). Objectif unique : prouver la faisabilité
// technique de l'échange en temps réel avec le service client
// (Business Requirements V2 > "Contact du service client" > "Contact synchrone").

const WS_URL = "ws://localhost:8887/chat";
const HISTORY_URL = "http://localhost:8080/history";

interface ChatMessage {
  id: string;
  sender: string;
  content: string;
  sentAt: string;
}

const messagesEl = document.getElementById("messages") as HTMLDivElement;
const statusEl = document.getElementById("status") as HTMLDivElement;
const formEl = document.getElementById("chat-form") as HTMLFormElement;
const contentEl = document.getElementById("content") as HTMLInputElement;
const identityEl = document.getElementById("identity") as HTMLSelectElement;

function renderMessage(message: ChatMessage): void {
  const row = document.createElement("div");
  row.className = "msg";

  const sender = document.createElement("span");
  sender.className = "sender";
  sender.textContent = message.sender + ":";

  const content = document.createElement("span");
  content.textContent = message.content; // textContent : pas d'injection HTML possible

  const time = document.createElement("span");
  time.className = "time";
  time.textContent = new Date(message.sentAt).toLocaleTimeString();

  row.append(sender, content, time);
  messagesEl.appendChild(row);
  messagesEl.scrollTop = messagesEl.scrollHeight;
}

async function loadHistory(): Promise<void> {
  const response = await fetch(HISTORY_URL);
  const history: ChatMessage[] = await response.json();
  history.forEach(renderMessage);
}

function connect(): WebSocket {
  const socket = new WebSocket(WS_URL);

  socket.addEventListener("open", () => {
    statusEl.textContent = "Connecté";
  });

  socket.addEventListener("close", () => {
    statusEl.textContent = "Déconnecté";
  });

  socket.addEventListener("error", () => {
    statusEl.textContent = "Erreur de connexion";
  });

  socket.addEventListener("message", (event: MessageEvent<string>) => {
    const message: ChatMessage = JSON.parse(event.data);
    renderMessage(message);
  });

  return socket;
}

const socket = connect();

formEl.addEventListener("submit", (event: SubmitEvent) => {
  event.preventDefault();
  const content = contentEl.value.trim();
  if (!content || socket.readyState !== WebSocket.OPEN) {
    return;
  }
  socket.send(JSON.stringify({ sender: identityEl.value, content }));
  contentEl.value = "";
});

loadHistory().catch(() => {
  statusEl.textContent = "Historique indisponible";
});
