-- ============================================================
-- Banking Management System - Triggers (Oracle)
-- ============================================================

-- 1. Log every new transaction into Transaction_Audit
CREATE OR REPLACE TRIGGER trg_transaction_audit
AFTER INSERT ON Transactions
FOR EACH ROW
BEGIN
    INSERT INTO Transaction_Audit (
        transaction_id,
        account_number,
        transaction_type,
        amount,
        transaction_date
    )
    VALUES (
        :NEW.transaction_id,
        :NEW.account_number,
        :NEW.transaction_type,
        :NEW.amount,
        :NEW.transaction_date
    );
END;
/

-- 2. Block any balance update that would drop below zero
CREATE OR REPLACE TRIGGER trg_prevent_overdraft
BEFORE UPDATE OF balance ON Account
FOR EACH ROW
BEGIN
    IF :NEW.balance < 0 THEN
        RAISE_APPLICATION_ERROR(
            -20010,
            'Transaction rejected: Insufficient account balance!'
        );
    END IF;
END;
/

-- 3. Keep Account.last_transaction_date up to date automatically
CREATE OR REPLACE TRIGGER trg_update_last_txn_date
AFTER INSERT ON Transactions
FOR EACH ROW
BEGIN
    UPDATE Account
    SET last_transaction_date = NVL(:NEW.transaction_date, SYSTIMESTAMP)
    WHERE account_number = :NEW.account_number;
END;
/
