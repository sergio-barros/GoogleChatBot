const mysql = require('mysql2/promise');
const db = require('../db');

async function registrarLog({ usuario, acaoLog, resposta_id = null, dados_anteriores = null, dados_novos = null, chatId = null }) {
    const conn = await db.getConnection();
    console.log('[DB] Conexão aberta');
    await conn.execute(
        `INSERT INTO log_respostas 
     (usuario, acaoLog, resposta_id, dados_anteriores, dados_novos, chatId)
     VALUES (?, ?, ?, ?, ?, ?)`,
        [usuario, acaoLog, resposta_id, dados_anteriores, dados_novos, chatId]
    );

    if (conn) conn.release();
    console.log('[DB] Conexão liberada');
}

module.exports = { registrarLog };
