const express = require("express");
const banking = require("../db/bankingService");

const router = express.Router();

router.get("/", (req, res) => {
  if (req.session.accountNumber) return res.redirect("/dashboard");
  res.render("auth/login", {
    title: "Customer Login",
    prefillAccount: req.query.account || "",
  });
});

router.post("/", async (req, res) => {
  const rawAccount = (req.body.account_number || "").trim();
  const pin = (req.body.pin || "").trim();
  const accountNumber = Number(rawAccount);

  if (!Number.isInteger(accountNumber) || accountNumber <= 0) {
    req.flash("error", "Account number must be numeric.");
    return res.redirect("/");
  }

  try {
    const matched = await banking.authenticateUser(accountNumber, pin);
    if (matched) {
      req.session.accountNumber = matched;
      req.session.isAdmin = false;
      return res.redirect("/dashboard");
    }
    req.flash("error", "Invalid account number or PIN.");
    return res.redirect(`/?account=${encodeURIComponent(rawAccount)}`);
  } catch (err) {
    req.flash("error", err.message);
    return res.redirect("/");
  }
});

router.get("/register", (req, res) => {
  if (req.session.accountNumber) return res.redirect("/dashboard");
  res.render("auth/register", { title: "Open Account", form: {} });
});

router.post("/register", async (req, res) => {
  const form = {
    name: (req.body.name || "").trim(),
    email: (req.body.email || "").trim().toLowerCase(),
    phone: (req.body.phone || "").trim(),
    address: (req.body.address || "").trim(),
    account_type: (req.body.account_type || "Savings").trim(),
    initial_deposit: (req.body.initial_deposit || "0").trim() || "0",
  };
  const pin = (req.body.pin || "").trim();
  const confirmPin = (req.body.confirm_pin || "").trim();

  if (!form.name || !form.email || !pin) {
    req.flash("error", "Name, email, and PIN are required.");
    return res.render("auth/register", { title: "Open Account", form });
  }
  if (!/^\d{4,6}$/.test(pin)) {
    req.flash("error", "PIN must be 4 to 6 digits.");
    return res.render("auth/register", { title: "Open Account", form });
  }
  if (pin !== confirmPin) {
    req.flash("error", "PINs do not match.");
    return res.render("auth/register", { title: "Open Account", form });
  }

  const initialDeposit = Number(form.initial_deposit);
  if (Number.isNaN(initialDeposit) || initialDeposit < 0) {
    req.flash("error", "Initial deposit must be a valid non-negative number.");
    return res.render("auth/register", { title: "Open Account", form });
  }

  try {
    const newAccount = await banking.registerUser({
      name: form.name,
      email: form.email,
      phone: form.phone,
      address: form.address,
      pin,
      accountType: form.account_type,
      initialDeposit,
    });

    req.flash(
      "success",
      `Account created! Your Account Number is ${newAccount}. Log in with your PIN.`
    );
    return res.redirect(`/?account=${newAccount}`);
  } catch (err) {
    req.flash("error", err.message);
    return res.render("auth/register", { title: "Open Account", form });
  }
});

router.get("/admin-login", (req, res) => {
  if (req.session.isAdmin) return res.redirect("/admin");
  res.render("auth/admin_login", { title: "Manager Login" });
});

router.post("/admin-login", (req, res) => {
  const username = (req.body.username || "").trim();
  const password = (req.body.password || "").trim();

  const expectedUser = process.env.ADMIN_USERNAME || "admin";
  const expectedPass = process.env.ADMIN_PASSWORD || "q";

  if (username === expectedUser && password === expectedPass) {
    req.session.isAdmin = true;
    req.session.accountNumber = null;
    return res.redirect("/admin");
  }

  req.flash("error", "Invalid manager username or password.");
  return res.redirect("/admin-login");
});

router.get("/logout", (req, res) => {
  req.session.destroy(() => {
    res.redirect("/");
  });
});

module.exports = router;
