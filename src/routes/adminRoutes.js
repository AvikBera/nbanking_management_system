const express = require("express");
const banking = require("../db/bankingService");
const { requireAdmin } = require("../middleware/auth");

const router = express.Router();

router.get("/", requireAdmin, async (req, res, next) => {
  try {
    const { loanSummary, customers } = await banking.getAdminOverview();
    res.render("admin/overview", {
      title: "Manager Overview",
      loanSummary,
      customers,
    });
  } catch (err) {
    next(err);
  }
});

router.get("/branches", requireAdmin, async (req, res, next) => {
  try {
    const { branches, employees } = await banking.getBranchAndStaffData();
    res.render("admin/branches", {
      title: "Branches & Staff",
      branches,
      employees,
    });
  } catch (err) {
    next(err);
  }
});

router.get("/audit", requireAdmin, async (req, res, next) => {
  try {
    const logs = await banking.getAuditLog();
    res.render("admin/audit_log", {
      title: "Transaction Audit Log",
      logs,
    });
  } catch (err) {
    next(err);
  }
});

router.get("/interest", requireAdmin, async (req, res, next) => {
  try {
    const savingsAccounts = await banking.getActiveSavingsAccounts();
    res.render("admin/interest_batch", {
      title: "Monthly Interest Batch",
      savingsAccounts,
      defaultRatePct: 0.5,
    });
  } catch (err) {
    next(err);
  }
});

router.post("/interest", requireAdmin, async (req, res) => {
  const ratePct = Number(req.body.rate_percent);
  if (Number.isNaN(ratePct) || ratePct <= 0 || ratePct > 25) {
    req.flash("error", "Enter a valid monthly interest rate percentage (e.g. 0.5).");
    return res.redirect("/admin/interest");
  }

  try {
    const result = await banking.applyMonthlyInterest(ratePct / 100);
    req.flash(
      "success",
      `Credited ${ratePct}% monthly interest to ${result.updatedCount} active Savings account(s).`
    );
  } catch (err) {
    req.flash("error", err.message);
  }
  return res.redirect("/admin/interest");
});

module.exports = router;
