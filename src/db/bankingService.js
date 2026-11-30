const oracledb = require("oracledb");
const { withConnection } = require("../config/db");
const queries = require("./queries");

class BankingError extends Error {
  constructor(message) {
    super(message);
    this.name = "BankingError";
  }
}

function cleanOracleError(err) {
  if (!err || !err.message) return "Database operation failed.";
  const firstLine = err.message.split("\n")[0];
  return firstLine.replace(/^ORA-\d+:\s*/, "").trim();
}

function roundMoney(value) {
  return Math.round(Number(value) * 100) / 100;
}

async function executePlsql(sql, binds) {
  return withConnection(async (conn) => {
    try {
      return await conn.execute(sql, binds);
    } catch (err) {
      throw new BankingError(cleanOracleError(err));
    }
  });
}

async function authenticateUser(accountNumber, pin) {
  return withConnection(async (conn) => {
    const res = await conn.execute(queries.authenticateUser, {
      acc: accountNumber,
      pin,
    });
    return res.rows.length ? res.rows[0].account_number : null;
  });
}

async function registerUser({
  name,
  email,
  phone,
  address,
  pin,
  accountType,
  initialDeposit = 0,
}) {
  if (initialDeposit < 0) {
    throw new BankingError("Initial deposit cannot be negative.");
  }
  if (!["Savings", "Current"].includes(accountType)) {
    throw new BankingError("Account type must be Savings or Current.");
  }

  const res = await executePlsql(queries.registerProc, {
    name,
    email,
    phone,
    address,
    pin,
    accountType,
    initialDeposit: roundMoney(initialDeposit),
    outAccount: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
  });
  return res.outBinds.outAccount;
}

async function getAccountSummary(accountNumber) {
  return withConnection(async (conn) => {
    const res = await conn.execute(queries.getAccountSummary, {
      acc: accountNumber,
    });
    return res.rows.length ? res.rows[0] : null;
  });
}

async function calculateMonthlyInterest(balance, rate = 0.005) {
  if (balance < 0) throw new BankingError("Balance cannot be negative.");

  return withConnection(async (conn) => {
    try {
      const res = await conn.execute(queries.calculateInterest, {
        balance,
        rate,
      });
      return res.rows[0].interest;
    } catch (err) {
      throw new BankingError(cleanOracleError(err));
    }
  });
}

async function calculateEmi(principal, annualRate, months) {
  if (principal <= 0 || annualRate < 0 || months <= 0 || !Number.isInteger(months)) {
    throw new BankingError("Please enter valid loan values.");
  }

  return withConnection(async (conn) => {
    try {
      const res = await conn.execute(queries.calculateEmi, {
        principal,
        rate: annualRate,
        months,
      });
      return res.rows[0].emi;
    } catch (err) {
      throw new BankingError(cleanOracleError(err));
    }
  });
}

async function getTransactions(accountNumber, limit = null) {
  return withConnection(async (conn) => {
    const sql = limit
      ? queries.getRecentTransactions
      : queries.getAllTransactions;
    const binds = limit ? { acc: accountNumber, lim: limit } : { acc: accountNumber };
    const res = await conn.execute(sql, binds);
    return res.rows;
  });
}

async function getCustomerLoans(accountNumber) {
  return withConnection(async (conn) => {
    const res = await conn.execute(queries.getCustomerLoans, {
      acc: accountNumber,
    });
    return res.rows;
  });
}

async function depositAmount(accountNumber, amount) {
  if (amount <= 0) throw new BankingError("Deposit amount must be greater than zero.");

  await executePlsql(queries.depositProc, {
    acc: accountNumber,
    amount: roundMoney(amount),
  });
}

async function withdrawAmount(accountNumber, amount) {
  if (amount <= 0) throw new BankingError("Withdrawal amount must be greater than zero.");

  await executePlsql(queries.withdrawProc, {
    acc: accountNumber,
    amount: roundMoney(amount),
  });
}

async function transferAmount(fromAccount, toAccount, amount) {
  if (amount <= 0) throw new BankingError("Transfer amount must be greater than zero.");
  if (fromAccount === toAccount) {
    throw new BankingError("Cannot transfer to the same account.");
  }

  await executePlsql(queries.transferProc, {
    fromAcc: fromAccount,
    toAcc: toAccount,
    amount: roundMoney(amount),
  });
}

// --- Admin / Manager Services ---

async function getAdminOverview() {
  return withConnection(async (conn) => {
    const [loansRes, custRes] = await Promise.all([
      conn.execute(queries.adminLoanSummary),
      conn.execute(queries.adminCustomerDirectory),
    ]);
    return { loanSummary: loansRes.rows, customers: custRes.rows };
  });
}

async function getBranchAndStaffData() {
  return withConnection(async (conn) => {
    const [branchRes, empRes] = await Promise.all([
      conn.execute(queries.adminBranchSummary),
      conn.execute(queries.adminEmployees),
    ]);
    return { branches: branchRes.rows, employees: empRes.rows };
  });
}

async function getAuditLog() {
  return withConnection(async (conn) => {
    const res = await conn.execute(queries.adminAuditLog);
    return res.rows;
  });
}

async function getActiveSavingsAccounts() {
  return withConnection(async (conn) => {
    const res = await conn.execute(queries.activeSavingsAccounts);
    return res.rows;
  });
}

async function applyMonthlyInterest(rate = 0.005) {
  if (rate <= 0 || rate > 0.25) {
    throw new BankingError("Monthly interest rate must be between 0% and 25%.");
  }

  return withConnection(async (conn) => {
    const before = await conn.execute(queries.activeSavingsAccounts);
    try {
      await conn.execute(queries.applyMonthlyInterestProc, { rate });
    } catch (err) {
      throw new BankingError(cleanOracleError(err));
    }
    return { updatedCount: before.rows.length, rate };
  });
}

module.exports = {
  BankingError,
  authenticateUser,
  registerUser,
  getAccountSummary,
  calculateMonthlyInterest,
  calculateEmi,
  getTransactions,
  getCustomerLoans,
  depositAmount,
  withdrawAmount,
  transferAmount,
  getAdminOverview,
  getBranchAndStaffData,
  getAuditLog,
  getActiveSavingsAccounts,
  applyMonthlyInterest,
};
