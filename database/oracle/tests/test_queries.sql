-- ============================================================
-- Verification & Test Queries (Oracle)
-- Kept separate from DDL/DML setup scripts so setup runs cleanly.
-- ============================================================

-- 1. Inspect customers and their accounts
SELECT c.customer_id, c.name, c.phone,
       a.account_number, a.account_type, a.balance, a.status
FROM   Customer c
JOIN   Account a ON c.customer_id = a.customer_id
ORDER BY c.customer_id;

-- 2. Inspect employees by branch
SELECT e.employee_id, e.employee_name, e.designation,
       b.branch_name, b.location
FROM   Employee e
JOIN   Branch b ON e.branch_id = b.branch_id;

SELECT b.branch_name, COUNT(e.employee_id) AS total_employees
FROM   Branch b
LEFT JOIN Employee e ON b.branch_id = e.branch_id
GROUP BY b.branch_name;

-- 3. Loan summary by status
SELECT status, COUNT(*) AS total_loans, SUM(amount) AS total_amount
FROM   Loan
GROUP BY status;

-- 4. Test EMI and interest functions
SELECT loan_management_pkg.calculate_emi(500000, 8, 240) AS home_loan_emi FROM dual;
SELECT loan_management_pkg.calculate_emi(120000, 0, 12)  AS zero_interest_emi FROM dual;
SELECT core_banking_pkg.calculate_interest(50000)        AS default_interest FROM dual;

-- 5. Test deposit, withdraw, and fund transfer
BEGIN
    core_banking_pkg.deposit(100001, 5000);
    core_banking_pkg.withdraw(100001, 3000);
    core_banking_pkg.transfer_funds(100002, 100003, 2000);
END;
/

SELECT account_number, balance, last_transaction_date
FROM   Account
WHERE  account_number IN (100001, 100002, 100003)
ORDER BY account_number;

SELECT *
FROM   Transaction_Audit
ORDER BY audit_id DESC
FETCH FIRST 5 ROWS ONLY;

-- 6. Check compiled packages and triggers
SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_name IN ('CORE_BANKING_PKG', 'LOAN_MANAGEMENT_PKG');

SELECT trigger_name, status
FROM   user_triggers
WHERE  trigger_name IN (
    'TRG_TRANSACTION_AUDIT',
    'TRG_PREVENT_OVERDRAFT',
    'TRG_UPDATE_LAST_TXN_DATE'
);
