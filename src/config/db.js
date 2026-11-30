const oracledb = require("oracledb");

oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;

let pool = null;

/**
 * Initialize the Oracle DB connection pool using thin mode
 * (no Oracle Instant Client required).
 */
async function initPool() {
  if (pool) return pool;

  const createdPool = await oracledb.createPool({
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    connectString: process.env.DB_DSN,
    poolMin: 1,
    poolMax: 5,
    poolIncrement: 1,
  });

  try {
    const conn = await createdPool.getConnection();
    try {
      await conn.execute("SELECT 1 FROM dual");
    } finally {
      await conn.close();
    }
  } catch (err) {
    await createdPool.close(0).catch(() => {});
    throw err;
  }

  pool = createdPool;
  return pool;
}

/**
 * Close the Oracle DB connection pool gracefully.
 */
async function closePool() {
  if (!pool) return;
  const activePool = pool;
  pool = null;
  await activePool.close(10);
}

/**
 * Run a callback with an open Oracle connection and release it back to the pool.
 */
async function withConnection(fn) {
  if (!pool) {
    await initPool();
  }

  const conn = await pool.getConnection();
  try {
    return await fn(conn);
  } finally {
    await conn.close();
  }
}

module.exports = {
  initPool,
  closePool,
  withConnection,
};
