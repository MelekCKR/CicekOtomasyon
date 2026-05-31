const mysql = require('mysql2');

const pool = mysql.createPool({
    host: 'localhost',
    user: 'root',
    password: '123456', // Kendi belirlediğin MySQL şifreni yaz
    database: 'melek_cicekcilik',     // Güncel veritabanı adı
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
});

module.exports = pool.promise();