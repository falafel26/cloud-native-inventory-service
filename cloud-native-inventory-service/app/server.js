const express = require("express");
const { Pool } = require("pg");

const app = express();

app.use(express.json());

const pool = new Pool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  port: 5432
});

app.get("/", (req, res) => {
  res.json({
    service: "inventory-api",
    version: "1.0.0",
    status: "running"
  });
});

app.get("/products", (req, res) => {
  res.json([
    { id: 1, name: "Laptop", quantity: 20 },
    { id: 2, name: "Keyboard", quantity: 50 },
    { id: 3, name: "Mouse", quantity: 100 }
  ]);
});

app.get("/health", async (req, res) => {
  try {
    await pool.query("SELECT NOW()");
    res.status(200).json({
      status: "healthy"
    });
  } catch (err) {
    res.status(500).json({
      status: "unhealthy",
      error: err.message
    });
  }
});

app.listen(3000, () => {
  console.log("Inventory API started on port 3000");
});
