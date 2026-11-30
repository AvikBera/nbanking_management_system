/**
 * Centralized Oracle SQL and PL/SQL statements used across the application.
 * Keeps route handlers and services clean and easy to maintain.
 */

const queries = {
  authenticateUser: `
    SELECT a.account_number AS "account_number"
    FROM   Account a
    JOIN   Customer c ON a.customer_id = c.customer_id
    WHERE  a.account_number = :acc AND c.pin = :pin
  `,
  getAccountSummary: `
    SELECT a.account_number        AS "account_number",
           a.account_type          AS "account_type",
           a.balance               AS "balance",
           a.status                AS "status",
           TO_CHAR(a.last_transaction_date, 'YYYY-MM-DD HH24:MI:SS') AS "last_transaction_date",
           c.name                  AS "name",
           c.email                 AS "email",
           c.phone                 AS "phone"
    FROM   Account a
    JOIN   Customer c ON a.customer_id = c.customer_id
    WHERE  a.account_number = :acc
  `,
  calculateInterest: `
    SELECT core_banking_pkg.calculate_interest(:balance, :rate) AS "interest" FROM dual
  `,
  calculateEmi: `
    SELECT loan_management_pkg.calculate_emi(:principal, :rate, :months) AS "emi" FROM dual
  `,
  getRecentTransactions: `
    SELECT transaction_id   AS "transaction_id",
           transaction_type AS "transaction_type",
           amount           AS "amount",
           TO_CHAR(transaction_date, 'YYYY-MM-DD HH24:MI:SS') AS "transaction_date"
    FROM   Transactions
    WHERE  account_number = :acc
    ORDER BY transaction_date DESC, transaction_id DESC
    FETCH FIRST :lim ROWS ONLY
  `,
  getAllTransactions: `
    SELECT transaction_id   AS "transaction_id",
           transaction_type AS "transaction_type",
           amount           AS "amount",
           TO_CHAR(transaction_date, 'YYYY-MM-DD HH24:MI:SS') AS "transaction_date"
    FROM   Transactions
    WHERE  account_number = :acc
    ORDER BY transaction_date DESC, transaction_id DESC
  `,
  getCustomerLoans: `
    SELECT l.loan_id   AS "loan_id",
           l.loan_type AS "loan_type",
           l.amount    AS "amount",
           l.status    AS "status"
    FROM   Loan l
    JOIN   Account a ON l.customer_id = a.customer_id
    WHERE  a.account_number = :acc
    ORDER BY l.loan_id DESC
  `,
  depositProc: `BEGIN core_banking_pkg.deposit(:acc, :amount); END;`,
  withdrawProc: `BEGIN core_banking_pkg.withdraw(:acc, :amount); END;`,
  transferProc: `BEGIN core_banking_pkg.transfer_funds(:fromAcc, :toAcc, :amount); END;`,
  registerProc: `
    BEGIN
      core_banking_pkg.register_customer(
        :name, :email, :phone, :address, :pin, :accountType, :initialDeposit, :outAccount
      );
    END;
  `,
  applyMonthlyInterestProc: `BEGIN apply_monthly_interest(:rate); END;`,

  // Admin queries
  adminLoanSummary: `
    SELECT status      AS "status",
           COUNT(*)    AS "total_loans",
           SUM(amount) AS "total_amount"
    FROM   Loan
    GROUP BY status
    ORDER BY status
  `,
  adminCustomerDirectory: `
    SELECT c.customer_id    AS "customer_id",
           c.name           AS "name",
           c.phone          AS "phone",
           a.account_number AS "account_number",
           a.account_type   AS "account_type",
           a.balance        AS "balance",
           a.status         AS "status"
    FROM   Customer c
    JOIN   Account a ON c.customer_id = a.customer_id
    ORDER BY c.customer_id
  `,
  adminBranchSummary: `
    SELECT b.branch_id            AS "branch_id",
           b.branch_name          AS "branch_name",
           b.location             AS "location",
           COUNT(e.employee_id)   AS "total_employees"
    FROM   Branch b
    LEFT JOIN Employee e ON b.branch_id = e.branch_id
    GROUP BY b.branch_id, b.branch_name, b.location
    ORDER BY b.branch_id
  `,
  adminEmployees: `
    SELECT e.employee_id   AS "employee_id",
           e.employee_name AS "employee_name",
           e.designation   AS "designation",
           b.branch_name   AS "branch_name",
           b.location      AS "location"
    FROM   Employee e
    JOIN   Branch b ON e.branch_id = b.branch_id
    ORDER BY e.employee_id
  `,
  adminAuditLog: `
    SELECT audit_id         AS "audit_id",
           transaction_id   AS "transaction_id",
           account_number   AS "account_number",
           transaction_type AS "transaction_type",
           amount           AS "amount",
           TO_CHAR(transaction_date, 'YYYY-MM-DD HH24:MI:SS') AS "transaction_date",
           TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS')        AS "logged_at"
    FROM   Transaction_Audit
    ORDER BY audit_id DESC
    FETCH FIRST 50 ROWS ONLY
  `,
  activeSavingsAccounts: `
    SELECT a.account_number AS "account_number",
           c.name           AS "name",
           a.balance        AS "balance"
    FROM   Account a
    JOIN   Customer c ON a.customer_id = c.customer_id
    WHERE  a.status = 'Active' AND a.account_type = 'Savings'
    ORDER BY a.account_number
  `,
};

module.exports = queries;
