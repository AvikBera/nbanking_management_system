# Banking Management System (Node.js + Express + EJS)

A clean, human-written Node.js Banking Management System with both **Customer** and **Manager/Admin** dashboards, centralized SQL/PLSQL queries, and **Oracle Database** connectivity (via `oracledb` thin mode).

## Folder Structure

```text
banking_management_system_nodejs/
├── server.js                      # Entry point (starts Express on PORT 3000 & Oracle pool)
├── package.json                   # Dependencies and npm scripts
├── .env.example                   # Sample environment variables
├── src/
│   ├── app.js                     # Express, EJS, sessions, flash middleware
│   ├── config/
│   │   └── db.js                  # Oracle DB connection pool (thin mode)
│   ├── db/
│   │   ├── queries.js             # Centralized Oracle SQL & PL/SQL queries
│   │   └── bankingService.js      # Core banking & admin operations
│   ├── middleware/
│   │   └── auth.js                # Customer & Manager route guards
│   └── routes/
│       ├── authRoutes.js          # Login, Register, Manager Login, Logout
│       ├── customerRoutes.js      # Dashboard, Deposit, Withdraw, Transfer, Transactions, Loans
│       └── adminRoutes.js         # Manager Overview, Branches/Staff, Audit Log, Monthly Interest
├── database/
│   └── oracle/                    # Oracle CREATE TABLE, triggers, procedures, packages, setup_all.sql
├── views/                         # EJS templates (partials, auth, customer, admin)
└── public/                        # Modular CSS (tokens, layout, components) & JS
```

## Setup & Running with Oracle Database

1. Create all tables, triggers, procedures, and packages in Oracle SQL*Plus / SQLcl:
   ```bash
   cd database/oracle
   sqlplus bank_user/bank123@localhost/FREEPDB1 @setup_all.sql
   ```
2. Copy `.env.example` to `.env` and configure your Oracle credentials:
   ```env
   PORT=3000
   SESSION_SECRET=banking-dev-secret-2026
   DB_USER=bank_user
   DB_PASSWORD=bank123
   DB_DSN=localhost/FREEPDB1
   ADMIN_USERNAME=admin
   ADMIN_PASSWORD=admin123
   ```
3. Install dependencies and start the server:
   ```bash
   npm install
   npm start
   ```

Open `http://127.0.0.1:3000` in your browser. Node.js calls `core_banking_pkg` (`deposit`, `withdraw`, `transfer_funds`, `register_customer`, `calculate_interest`), `loan_management_pkg.calculate_emi`, and `apply_monthly_interest` directly.

* **Customer Demo Login:** Account `100001` &middot; PIN `1234` (or click **Open Account** to register `100006+`)
* **Manager Demo Login (`/admin-login`):** Username `admin` &middot; Password `admin123`
