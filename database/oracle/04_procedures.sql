-- ============================================================
-- Banking Management System - Standalone Functions & Procedures
-- ============================================================

CREATE OR REPLACE FUNCTION check_balance (
    p_account_number IN Account.account_number%TYPE
) RETURN NUMBER
IS
    v_balance Account.balance%TYPE;
    v_status  Account.status%TYPE;
BEGIN
    SELECT balance, status
    INTO   v_balance, v_status
    FROM   Account
    WHERE  account_number = p_account_number;

    IF v_status != 'Active' THEN
        RAISE_APPLICATION_ERROR(
            -20020,
            'Account ' || p_account_number || ' is not active (status: ' || v_status || ')'
        );
    END IF;

    RETURN v_balance;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(
            -20021,
            'Account ' || p_account_number || ' does not exist'
        );
END check_balance;
/

CREATE OR REPLACE FUNCTION calculate_interest (
    p_balance      IN NUMBER,
    p_monthly_rate IN NUMBER DEFAULT 0.005
) RETURN NUMBER
IS
BEGIN
    IF p_balance IS NULL OR p_balance < 0 THEN
        RAISE_APPLICATION_ERROR(-20025, 'Balance cannot be negative or NULL');
    END IF;

    RETURN ROUND(p_balance * p_monthly_rate, 2);
END calculate_interest;
/

CREATE OR REPLACE FUNCTION calculate_emi (
    p_principal   IN NUMBER,
    p_annual_rate IN NUMBER,
    p_months      IN NUMBER
) RETURN NUMBER
IS
    v_monthly_rate NUMBER;
    v_emi          NUMBER;
BEGIN
    IF p_principal IS NULL OR p_principal <= 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Loan amount must be greater than zero');
    END IF;

    IF p_annual_rate IS NULL OR p_annual_rate < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Interest rate cannot be negative or NULL');
    END IF;

    IF p_months IS NULL OR p_months <= 0 OR p_months <> TRUNC(p_months) THEN
        RAISE_APPLICATION_ERROR(-20003, 'Loan duration must be a positive whole number');
    END IF;

    v_monthly_rate := p_annual_rate / 1200;

    IF v_monthly_rate = 0 THEN
        v_emi := p_principal / p_months;
    ELSE
        v_emi := p_principal * v_monthly_rate *
                 POWER(1 + v_monthly_rate, p_months) /
                 (POWER(1 + v_monthly_rate, p_months) - 1);
    END IF;

    RETURN ROUND(v_emi, 2);
END calculate_emi;
/

CREATE OR REPLACE PROCEDURE deposit (
    p_account_number IN Account.account_number%TYPE,
    p_amount         IN NUMBER
)
IS
    v_status Account.status%TYPE;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE_APPLICATION_ERROR(-20022, 'Deposit amount must be greater than zero');
    END IF;

    SELECT status
    INTO   v_status
    FROM   Account
    WHERE  account_number = p_account_number
    FOR UPDATE;

    IF v_status != 'Active' THEN
        RAISE_APPLICATION_ERROR(
            -20020,
            'Account ' || p_account_number || ' is not active (status: ' || v_status || ')'
        );
    END IF;

    UPDATE Account
    SET    balance = balance + p_amount
    WHERE  account_number = p_account_number;

    INSERT INTO Transactions (account_number, transaction_type, amount)
    VALUES (p_account_number, 'Deposit', p_amount);

    COMMIT;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20021, 'Account ' || p_account_number || ' does not exist');
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END deposit;
/

CREATE OR REPLACE PROCEDURE withdraw (
    p_account_number IN Account.account_number%TYPE,
    p_amount         IN NUMBER
)
IS
    v_status  Account.status%TYPE;
    v_balance Account.balance%TYPE;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE_APPLICATION_ERROR(-20022, 'Withdrawal amount must be greater than zero');
    END IF;

    SELECT status, balance
    INTO   v_status, v_balance
    FROM   Account
    WHERE  account_number = p_account_number
    FOR UPDATE;

    IF v_status != 'Active' THEN
        RAISE_APPLICATION_ERROR(
            -20020,
            'Account ' || p_account_number || ' is not active (status: ' || v_status || ')'
        );
    END IF;

    IF v_balance < p_amount THEN
        RAISE_APPLICATION_ERROR(-20024, 'Insufficient balance in account ' || p_account_number);
    END IF;

    UPDATE Account
    SET    balance = balance - p_amount
    WHERE  account_number = p_account_number;

    INSERT INTO Transactions (account_number, transaction_type, amount)
    VALUES (p_account_number, 'Withdraw', p_amount);

    COMMIT;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20021, 'Account ' || p_account_number || ' does not exist');
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END withdraw;
/

CREATE OR REPLACE PROCEDURE transfer_funds (
    p_from_account IN Account.account_number%TYPE,
    p_to_account   IN Account.account_number%TYPE,
    p_amount       IN NUMBER
)
IS
    v_from_status  Account.status%TYPE;
    v_from_balance Account.balance%TYPE;
    v_to_status    Account.status%TYPE;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE_APPLICATION_ERROR(-20022, 'Transfer amount must be greater than zero');
    END IF;

    IF p_from_account = p_to_account THEN
        RAISE_APPLICATION_ERROR(-20023, 'Cannot transfer to the same account');
    END IF;

    SELECT status, balance
    INTO   v_from_status, v_from_balance
    FROM   Account
    WHERE  account_number = p_from_account
    FOR UPDATE;

    SELECT status
    INTO   v_to_status
    FROM   Account
    WHERE  account_number = p_to_account
    FOR UPDATE;

    IF v_from_status != 'Active' THEN
        RAISE_APPLICATION_ERROR(-20020, 'Source account ' || p_from_account || ' is not active');
    END IF;

    IF v_to_status != 'Active' THEN
        RAISE_APPLICATION_ERROR(-20020, 'Destination account ' || p_to_account || ' is not active');
    END IF;

    IF v_from_balance < p_amount THEN
        RAISE_APPLICATION_ERROR(-20024, 'Insufficient balance in account ' || p_from_account);
    END IF;

    UPDATE Account
    SET    balance = balance - p_amount
    WHERE  account_number = p_from_account;

    UPDATE Account
    SET    balance = balance + p_amount
    WHERE  account_number = p_to_account;

    INSERT INTO Transactions (account_number, transaction_type, amount)
    VALUES (p_from_account, 'Transfer', p_amount);

    INSERT INTO Transactions (account_number, transaction_type, amount)
    VALUES (p_to_account, 'Transfer', p_amount);

    COMMIT;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20021, 'One of the accounts does not exist');
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END transfer_funds;
/

-- Register a new customer and open their initial bank account
CREATE OR REPLACE PROCEDURE register_customer (
    p_name            IN  Customer.name%TYPE,
    p_email           IN  Customer.email%TYPE,
    p_phone           IN  Customer.phone%TYPE,
    p_address         IN  Customer.address%TYPE,
    p_pin             IN  Customer.pin%TYPE,
    p_account_type    IN  Account.account_type%TYPE,
    p_initial_deposit IN  NUMBER DEFAULT 0,
    p_account_number  OUT Account.account_number%TYPE
)
IS
    v_customer_id Customer.customer_id%TYPE;
BEGIN
    IF p_initial_deposit IS NULL OR p_initial_deposit < 0 THEN
        RAISE_APPLICATION_ERROR(-20026, 'Initial deposit cannot be negative');
    END IF;

    INSERT INTO Customer (name, email, phone, address, pin)
    VALUES (p_name, p_email, p_phone, p_address, p_pin)
    RETURNING customer_id INTO v_customer_id;

    p_account_number := account_num_seq.NEXTVAL;

    INSERT INTO Account (account_number, customer_id, account_type, balance, status)
    VALUES (p_account_number, v_customer_id, p_account_type, p_initial_deposit, 'Active');

    IF p_initial_deposit > 0 THEN
        INSERT INTO Transactions (account_number, transaction_type, amount)
        VALUES (p_account_number, 'Deposit', p_initial_deposit);
    END IF;

    COMMIT;

EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20027, 'An account with this email already exists');
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END register_customer;
/

-- Credit monthly interest to all active Savings accounts using a cursor
CREATE OR REPLACE PROCEDURE apply_monthly_interest (
    p_monthly_rate IN NUMBER DEFAULT 0.005
)
IS
    CURSOR c_savings_accounts IS
        SELECT account_number, balance
        FROM   Account
        WHERE  status = 'Active'
          AND  account_type = 'Savings'
        FOR UPDATE OF balance;

    v_interest NUMBER(12,2);
    v_count    NUMBER := 0;
BEGIN
    FOR rec IN c_savings_accounts LOOP
        v_interest := ROUND(rec.balance * p_monthly_rate, 2);

        IF v_interest > 0 THEN
            UPDATE Account
            SET    balance = balance + v_interest
            WHERE  CURRENT OF c_savings_accounts;

            v_count := v_count + 1;
            DBMS_OUTPUT.PUT_LINE(
                'Account: ' || rec.account_number ||
                ' | Interest: ' || v_interest ||
                ' | New Balance: ' || (rec.balance + v_interest)
            );
        END IF;
    END LOOP;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Total savings accounts updated: ' || v_count);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END apply_monthly_interest;
/
