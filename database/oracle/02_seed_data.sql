-- ============================================================
-- Banking Management System - Sample Seed Data (Oracle)
-- ============================================================

-- Customers
INSERT INTO Customer (name, email, phone, address, pin)
VALUES ('Jack Smith', 'jack@gmail.com', '9876543210', 'Patiala', '1234');

INSERT INTO Customer (name, email, phone, address, pin)
VALUES ('Rahul Sharma', 'rahul@gmail.com', '9876543211', 'Chandigarh', '1111');

INSERT INTO Customer (name, email, phone, address, pin)
VALUES ('Priya Verma', 'priya@gmail.com', '9876543212', 'Delhi', '2222');

INSERT INTO Customer (name, email, phone, address, pin)
VALUES ('Aman Singh', 'aman@gmail.com', '9876543213', 'Ludhiana', '3333');

INSERT INTO Customer (name, email, phone, address, pin)
VALUES ('Neha Kapoor', 'neha@gmail.com', '9876543214', 'Amritsar', '4444');

-- Accounts (fixed customer_id for account 100005: 5 instead of invalid 21)
INSERT INTO Account (account_number, customer_id, account_type, balance, status)
VALUES (100001, 1, 'Savings', 50000.00, 'Active');

INSERT INTO Account (account_number, customer_id, account_type, balance, status)
VALUES (100002, 2, 'Savings', 25000.00, 'Active');

INSERT INTO Account (account_number, customer_id, account_type, balance, status)
VALUES (100003, 3, 'Current', 120000.00, 'Active');

INSERT INTO Account (account_number, customer_id, account_type, balance, status)
VALUES (100004, 4, 'Savings', 35000.00, 'Active');

INSERT INTO Account (account_number, customer_id, account_type, balance, status)
VALUES (100005, 5, 'Current', 80000.00, 'Active');

-- Branches
INSERT INTO Branch (branch_name, location)
VALUES ('Patiala Main Branch', 'Patiala');

INSERT INTO Branch (branch_name, location)
VALUES ('Chandigarh Branch', 'Chandigarh');

INSERT INTO Branch (branch_name, location)
VALUES ('Rajpura Branch', 'Rajpura');

-- Employees
INSERT INTO Employee (branch_id, employee_name, designation)
VALUES (1, 'Rohit Mehra', 'Manager');

INSERT INTO Employee (branch_id, employee_name, designation)
VALUES (1, 'Simran Kaur', 'Cashier');

INSERT INTO Employee (branch_id, employee_name, designation)
VALUES (2, 'Vikas Sharma', 'Manager');

-- Loans
INSERT INTO Loan (customer_id, loan_type, amount, status)
VALUES (1, 'Home Loan', 500000.00, 'Approved');

INSERT INTO Loan (customer_id, loan_type, amount, status)
VALUES (3, 'Education Loan', 200000.00, 'Pending');

COMMIT;
