const mysql = require('mysql2/promise');
const db = require('../db');

async function registrarLog({ usuario, acao, resposta_id = null, dados_anteriores = null, dados_novos = null, chatId = null }) {
    const conn = await db.getConnection();

    await conn.execute(
        `INSERT INTO log_respostas 
     (usuario, acao, resposta_id, dados_anteriores, dados_novos, chatId)
     VALUES (?, ?, ?, ?, ?, ?)`,
        [usuario, acao, resposta_id, dados_anteriores, dados_novos, chatId]
    );

    conn.release();
}

module.exports = { registrarLog };
