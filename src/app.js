const path = require("path");
const express = require("express");
const session = require("express-session");

const authRoutes = require("./routes/authRoutes");
const customerRoutes = require("./routes/customerRoutes");
const adminRoutes = require("./routes/adminRoutes");

const app = express();

app.set("view engine", "ejs");
app.set("views", path.join(__dirname, "..", "views"));

app.use(express.urlencoded({ extended: true }));
app.use(express.json());
app.use(express.static(path.join(__dirname, "..", "public")));

app.use(
  session({
    secret: process.env.SESSION_SECRET || "dev-secret-change-me",
    resave: false,
    saveUninitialized: false,
    cookie: {
      httpOnly: true,
      sameSite: "lax",
    },
  })
);

// Lightweight flash helper + shared template locals
app.use((req, res, next) => {
  req.flash = (type, message) => {
    req.session.flashes = req.session.flashes || [];
    req.session.flashes.push({ type, message });
  };

  res.locals.flashes = req.session.flashes || [];
  req.session.flashes = [];

  res.locals.session = req.session;
  res.locals.formatINR = (num) =>
    Number(num || 0).toLocaleString("en-IN", {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    });

  next();
});

app.use("/", authRoutes);
app.use("/", customerRoutes);
app.use("/admin", adminRoutes);

// Fallback 404
app.use((req, res) => {
  res.status(404).send("Page not found.");
});

// Generic error handler
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).send("Something went wrong on the server.");
});

module.exports = app;
