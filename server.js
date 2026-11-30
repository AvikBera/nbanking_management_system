require("dotenv").config();

const app = require("./src/app");
const { initPool, closePool } = require("./src/config/db");

const PORT = Number(process.env.PORT) || 3000;

let server = null;
let isShuttingDown = false;

async function shutdown(signal) {
  if (isShuttingDown) return;
  isShuttingDown = true;
  console.log(`\nReceived ${signal}. Closing server and Oracle connection pool...`);

  try {
    if (server) {
      await new Promise((resolve, reject) => {
        server.close((err) => (err ? reject(err) : resolve()));
      });
    }
    await closePool();
    console.log("Shutdown complete.");
    process.exit(0);
  } catch (err) {
    console.error("Error during shutdown:", err);
    process.exit(1);
  }
}

async function start() {
  try {
    await initPool();
    console.log("Connected to Oracle Database pool.");
    server = app.listen(PORT, () => {
      console.log(`Patiala Bank server running at http://127.0.0.1:${PORT} (DB: Oracle)`);
    });
  } catch (err) {
    console.error("Failed to start server:", err);
    process.exit(1);
  }
}

process.on("SIGINT", () => shutdown("SIGINT"));
process.on("SIGTERM", () => shutdown("SIGTERM"));

start();
