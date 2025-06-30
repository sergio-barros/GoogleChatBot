const mysql = require('mysql2/promise');

const pool = mysql.createPool({
    host: 'localhost', //'10.180.100.99',
    user: 'root', //'user_aplicacao',
    password: 'Str21ong24@1', //'G3f@n',
    database: 'botSuporte',
    port: 3306,
    waitForConnections: true,
    connectionLimit: 100,
    queueLimit: 0
});

module.exports = pool;
