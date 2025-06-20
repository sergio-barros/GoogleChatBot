const mysql = require('mysql2/promise');

const pool = mysql.createPool({
    host: 'localhost',
    user: 'root',
    password: 'Str21ong24@1',
    database: 'botSuporte',
    port: 3306,
    waitForConnections: true,
    connectionLimit: 100,
    queueLimit: 0
});

module.exports = pool;
