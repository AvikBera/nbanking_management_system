-- ============================================================
-- Banking Management System - PL/SQL Packages (Oracle)
-- ============================================================

-- 1. Core Banking Package
CREATE OR REPLACE PACKAGE core_banking_pkg AS

    FUNCTION check_balance(
        p_account_number IN Account.account_number%TYPE
    ) RETURN NUMBER;

    FUNCTION calculate_interest(
        p_balance      IN NUMBER,
        p_monthly_rate IN NUMBER DEFAULT 0.005
    ) RETURN NUMBER;

    PROCEDURE deposit(
        p_account_number IN Account.account_number%TYPE,
        p_amount         IN NUMBER
    );

    PROCEDURE withdraw(
        p_account_number IN Account.account_number%TYPE,
        p_amount         IN NUMBER
    );

    PROCEDURE transfer_funds(
        p_from_account IN Account.account_number%TYPE,
        p_to_account   IN Account.account_number%TYPE,
        p_amount       IN NUMBER
    );

    PROCEDURE register_customer(
        p_name            IN  Customer.name%TYPE,
        p_email           IN  Customer.email%TYPE,
        p_phone           IN  Customer.phone%TYPE,
        p_address         IN  Customer.address%TYPE,
        p_pin             IN  Customer.pin%TYPE,
        p_account_type    IN  Account.account_type%TYPE,
        p_initial_deposit IN  NUMBER DEFAULT 0,
        p_account_number  OUT Account.account_number%TYPE
    );

END core_banking_pkg;
/

CREATE OR REPLACE PACKAGE BODY core_banking_pkg AS

    FUNCTION check_balance(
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
            RAISE_APPLICATION_ERROR(-20021, 'Account ' || p_account_number || ' does not exist');
    END check_balance;

    FUNCTION calculate_interest(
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

    PROCEDURE deposit(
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

    PROCEDURE withdraw(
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

    PROCEDURE transfer_funds(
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

    PROCEDURE register_customer(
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

END core_banking_pkg;
/

-- 2. Loan Management Package
CREATE OR REPLACE PACKAGE loan_management_pkg AS

    FUNCTION calculate_emi(
        p_principal   NUMBER,
        p_annual_rate NUMBER,
        p_months      NUMBER
    ) RETURN NUMBER;

END loan_management_pkg;
/

CREATE OR REPLACE PACKAGE BODY loan_management_pkg AS

    FUNCTION calculate_emi(
        p_principal   NUMBER,
        p_annual_rate NUMBER,
        p_months      NUMBER
    ) RETURN NUMBER
    IS
        v_monthly_rate NUMBER;
        v_emi          NUMBER;
    BEGIN
        IF p_principal IS NULL OR p_principal <= 0
           OR p_annual_rate IS NULL OR p_annual_rate < 0
           OR p_months IS NULL OR p_months <= 0
           OR p_months <> TRUNC(p_months) THEN
            RAISE_APPLICATION_ERROR(-20001, 'Invalid loan details!');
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

END loan_management_pkg;
/
