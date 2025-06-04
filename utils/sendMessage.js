const db = require('../db');
const axios = require('axios');

async function sendMessageToChat(chatId, mensagem) {
  let conn;
  try {
    conn = await db.getConnection();
    console.log('[DB] Conexão aberta');
    const [rows] = await conn.execute(
      'SELECT webhookUrl FROM espacos WHERE chatId = ?',
      [chatId]
    );

    if (rows.length === 0 || !rows[0].webhookUrl) {
      console.warn(`Webhook não encontrado para chatId: ${chatId}`);
      return;
    }

    const url = rows[0].webhookUrl;

    const payload = {
      text: mensagem,
    };

    await axios.post(url, payload);
    console.log(`✅ Mensagem enviada para o espaço ${chatId}`);
  } catch (err) {
    console.error(`❌ Erro ao enviar mensagem para ${chatId}:`, err.message);
  } finally {
    if (conn) conn.release();
    console.log('[DB] Conexão liberada');
  }
}

module.exports = { sendMessageToChat };
