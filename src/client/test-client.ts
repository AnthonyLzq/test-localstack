import * as dotenv from "dotenv";
import WebSocket from "ws";

dotenv.config();

const AWS_WS_URL = process.env.AWS_WS_URL;

if (!AWS_WS_URL) {
  console.error("Error: AWS_WS_URL no configurado en .env");
  process.exit(1);
}

console.log("🔌 Conectando a:", AWS_WS_URL);

const ws = new WebSocket(AWS_WS_URL);

ws.on("open", () => {
  console.log("✅ Conectado al WebSocket\n");

  // Enviar mensaje de prueba
  setTimeout(() => {
    const message = {
      message: "Hola desde TypeScript!",
      broadcast: true,
    };
    console.log("📤 Enviando:", message);
    ws.send(JSON.stringify(message));
  }, 1000);

  // Enviar otro mensaje sin broadcast
  setTimeout(() => {
    const message = {
      message: "Mensaje privado",
      broadcast: false,
    };
    console.log("📤 Enviando:", message);
    ws.send(JSON.stringify(message));
  }, 2000);

  // Cerrar después de 5 segundos
  setTimeout(() => {
    console.log("\n👋 Cerrando conexión...");
    ws.close();
  }, 5000);
});

ws.on("message", (data: WebSocket.Data) => {
  const message = JSON.parse(data.toString());
  console.log("📥 Recibido:", message);
});

ws.on("close", () => {
  console.log("❌ Conexión cerrada");
  process.exit(0);
});

ws.on("error", (error) => {
  console.error("❌ Error:", error.message);
  process.exit(1);
});
