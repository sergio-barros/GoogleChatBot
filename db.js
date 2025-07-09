const mysql = require('mysql2/promise');

const pool = mysql.createPool({
    host: '10.180.100.99',
    user: 'user_aplicacao',
    password: 'G3f@n',
    database: 'botSuporte',
    port: 3306,
    waitForConnections: true,
    connectionLimit: 100,
    queueLimit: 0
});

module.exports = pool;
