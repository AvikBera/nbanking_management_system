const express = require("express");
const banking = require("../db/bankingService");
const { requireCustomer } = require("../middleware/auth");

const router = express.Router();

router.get("/dashboard", requireCustomer, async (req, res, next) => {
  try {
    const accNo = req.session.accountNumber;
    const account = await banking.getAccountSummary(accNo);
    if (!account) {
      req.session.destroy(() => res.redirect("/"));
      return;
    }

    const [transactions, estimatedInterest] = await Promise.all([
      banking.getTransactions(accNo, 5),
      account.account_type === "Savings"
        ? banking.calculateMonthlyInterest(account.balance)
        : Promise.resolve(0),
    ]);

    res.render("customer/dashboard", {
      title: "Dashboard",
      account,
      transactions,
      estimatedInterest,
    });
  } catch (err) {
    next(err);
  }
});

router.get("/deposit", requireCustomer, (req, res) => {
  res.render("customer/deposit", { title: "Deposit Funds" });
});

router.post("/deposit", requireCustomer, async (req, res) => {
  const amount = Number(req.body.amount);
  if (Number.isNaN(amount) || amount <= 0) {
    req.flash("error", "Please enter a valid positive amount.");
    return res.redirect("/deposit");
  }

  try {
    await banking.depositAmount(req.session.accountNumber, amount);
    req.flash("success", `Deposited ₹${res.locals.formatINR(amount)} successfully.`);
    return res.redirect("/dashboard");
  } catch (err) {
    req.flash("error", err.message);
    return res.redirect("/deposit");
  }
});

router.get("/withdraw", requireCustomer, (req, res) => {
  res.render("customer/withdraw", { title: "Withdraw Funds" });
});

router.post("/withdraw", requireCustomer, async (req, res) => {
  const amount = Number(req.body.amount);
  if (Number.isNaN(amount) || amount <= 0) {
    req.flash("error", "Please enter a valid positive amount.");
    return res.redirect("/withdraw");
  }

  try {
    await banking.withdrawAmount(req.session.accountNumber, amount);
    req.flash("success", `Withdrew ₹${res.locals.formatINR(amount)} successfully.`);
    return res.redirect("/dashboard");
  } catch (err) {
    req.flash("error", err.message);
    return res.redirect("/withdraw");
  }
});

router.get("/transfer", requireCustomer, (req, res) => {
  res.render("customer/transfer", { title: "Transfer Funds" });
});

router.post("/transfer", requireCustomer, async (req, res) => {
  const toAccount = Number(req.body.to_account);
  const amount = Number(req.body.amount);

  if (!Number.isInteger(toAccount) || Number.isNaN(amount) || amount <= 0) {
    req.flash("error", "Please enter a valid recipient account and amount.");
    return res.redirect("/transfer");
  }

  try {
    await banking.transferAmount(req.session.accountNumber, toAccount, amount);
    req.flash(
      "success",
      `Transferred ₹${res.locals.formatINR(amount)} to account #${toAccount}.`
    );
    return res.redirect("/dashboard");
  } catch (err) {
    req.flash("error", err.message);
    return res.redirect("/transfer");
  }
});

router.get("/transactions", requireCustomer, async (req, res, next) => {
  try {
    const transactions = await banking.getTransactions(req.session.accountNumber);
    res.render("customer/transactions", {
      title: "Transaction History",
      transactions,
    });
  } catch (err) {
    next(err);
  }
});

router.get("/loans", requireCustomer, async (req, res, next) => {
  try {
    const loans = await banking.getCustomerLoans(req.session.accountNumber);
    res.render("customer/loans", {
      title: "Loans & EMI",
      loans,
      emiResult: null,
      emiForm: { principal: "500000", annual_rate: "8", months: "240" },
    });
  } catch (err) {
    next(err);
  }
});

router.post("/loans", requireCustomer, async (req, res, next) => {
  try {
    const loans = await banking.getCustomerLoans(req.session.accountNumber);
    const emiForm = {
      principal: (req.body.principal || "").trim(),
      annual_rate: (req.body.annual_rate || "").trim(),
      months: (req.body.months || "").trim(),
    };

    let emiResult = null;
    try {
      emiResult = await banking.calculateEmi(
        Number(emiForm.principal),
        Number(emiForm.annual_rate),
        parseInt(emiForm.months, 10)
      );
    } catch (err) {
      req.flash("error", err.message);
    }

    res.render("customer/loans", {
      title: "Loans & EMI",
      loans,
      emiResult,
      emiForm,
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
