const express = require('express');
const mysql = require('mysql2/promise');
const app = express();
const port = process.env.PORT || 3000;

app.use(express.json());

// Conexão com o MariaDB
const pool = mysql.createPool({
  host: 'localhost',
  user: 'root', //'user_aplicacao',
  password: 'Str21ong24@1', //'G3f@n',
  database: 'botSuporte',
  port: 3306,
  waitForConnections: true,
  connectionLimit: 10, // ajuste conforme a capacidade do seu MySQL
  queueLimit: 0
});

// Função principal de resposta
app.post('/', async (req, res) => {
  console.log("Mensagem recebida:", JSON.stringify(req.body, null, 2));

  
  const userId = req.body.user?.name;
  const spaceId = req.body.space?.name;
  // const messageText = req.body.message?.text?.toLowerCase().trim() || "";     #Aqui utilizamos o text, o qual inclui todo texto, incluindo a meção do nome do bot.
  const messageText = (req.body.message?.argumentText || '').toLowerCase().trim();

  if (req.body.space?.type === 'ROOM') {
    const arg = req.body.message?.argumentText?.trim() || '';
    if (arg === '') {
      return res.json({
        text: 'Você mencionou o bot, mas não informou um comando. Use, por exemplo: `/ajuda` ou `/inicio`.'
      });
    }
    if (!arg.startsWith('/')) {
      return res.json({
        text: 'Comando inválido. Lembre-se de iniciar com `/` e mencionar o bot, por exemplo: `@Bot Suporte FarmaSESI /ajuda`.'
      });
    }
  }  

  if (!userId || !spaceId || !messageText) {
    console.log(`UserId ${userId}, SpaceId ${spaceId}, Messagem ${messageText}`);    
    return res.json({ text: "Não consegui entender sua mensagem." });
  }

  const conn = await pool.getConnection();
  let sessao = [];
  try {
  // Verifica sessão atual do usuário
  const [rows] = await conn.execute(
    'SELECT * FROM sessao_usuario WHERE usuario_id = ? AND espaco_id = ?',
    [userId, spaceId],
  );
  sessao = rows
 } catch (err) {
    console.error('Erro ao executar alerta:', err);
  } finally {
    if (conn) conn.release(); // devolve a conexão ao pool
  }

  let respostaEncontrada = null;

  // Se for comando (ex: /inicio)
  if (messageText.startsWith('/')) {
    const comando = messageText.slice(1); // remove a barra
    const [result] = await conn.execute(
      'SELECT * FROM respostas WHERE tipo = "comando" AND LOWER(gatilho) = ?',
      [comando]
    );
    if (result.length > 0) {
      respostaEncontrada = result[0];
    
      let respostaFinal = respostaEncontrada.resposta;
    
      if (respostaEncontrada.proximo) {
        const [proxima] = await conn.execute(
          'SELECT * FROM respostas WHERE id = ?',
          [respostaEncontrada.proximo]
        );
        if (proxima.length > 0) {
          respostaFinal += '\n\n' + proxima[0].resposta;
        }
      }
    
      // Atualiza ou cria a sessão
      if (sessao.length > 0) {
        await conn.execute(
          'UPDATE sessao_usuario SET ultimo_id_resposta = ? WHERE id = ?',
          [respostaEncontrada.id, sessao[0].id]
        );
      } else {
        await conn.execute(
          'INSERT INTO sessao_usuario (usuario_id, espaco_id, ultimo_id_resposta) VALUES (?, ?, ?)',
          [userId, spaceId, respostaEncontrada.id]
        );
      }
    
      await conn.release();
      return res.json({ text: respostaFinal });
    }    
  } else {
    // Se já existe uma sessão, tentar encontrar resposta vinculada
    if (sessao.length > 0) {
      const ultimoId = sessao[0].ultimo_id_resposta;
      const [result] = await conn.execute(
        'SELECT * FROM respostas WHERE LOWER(gatilho) = ? AND (id = ? OR ? IS NULL OR id IN (SELECT proximo FROM respostas WHERE id = ?))',
        [messageText, sessao[0].ultimo_id_resposta, sessao[0].ultimo_id_resposta, sessao[0].ultimo_id_resposta]
      );      
      if (result.length > 0) {
        respostaEncontrada = result[0];

        // Atualiza próxima etapa da sessão (se houver)
        await conn.execute(
          'UPDATE sessao_usuario SET ultimo_id_resposta = ? WHERE id = ?',
          [respostaEncontrada.proximo || null, sessao[0].id]
        );
      }
    }
  }

  await conn.release();

  if (respostaEncontrada) {
    return res.json({ text: respostaEncontrada.resposta });
  } else {
    console.log(`UserId ${userId}, SpaceId ${spaceId}, Messagem2 ${messageText}`); 
    return res.json({ text: "Não entendi sua resposta. Tente novamente ou envie /inicio." });
  }
});

const cron = require('node-cron');
const moment = require('moment');
const { sendMessageToChat } = require('./utils/sendMessage');

cron.schedule('* * * * *', async () => {
  const agora = moment().format('HH:mm');
  const hoje = moment().format('YYYY-MM-DD');
  const diaSemana = moment().isoWeekday(); // 1 (segunda) a 7 (domingo)
  const conn = await pool.getConnection();
  try {
  const [alertas] = await conn.execute(`
    SELECT * FROM alertas WHERE horario = ?
  `, [agora]);

  for (const alerta of alertas) {
    // Validação de encerramento
    if (alerta.dataFim && moment(hoje).isAfter(alerta.dataFim)) continue;
    if (alerta.qtdMaxima && alerta.executado >= alerta.qtdMaxima) continue;

    // Validação de recorrência
    let podeExecutar = false;

    switch (alerta.recorrencia) {
      case 'nenhum':
        podeExecutar = alerta.executado === 0;
        break;

      case 'diario':
        podeExecutar = true;
        break;

      case 'semanal':
        if (!alerta.intervalo) continue;
        const inicioSemana = moment(alerta.criado_em || alerta.dataInicio || hoje);
        const semanas = moment().diff(inicioSemana, 'weeks');
        podeExecutar = semanas % alerta.intervalo === 0;
        break;

      case 'mensal':
        if (!alerta.intervalo) continue;
        const inicioMes = moment(alerta.criado_em || alerta.dataInicio || hoje);
        const meses = moment().diff(inicioMes, 'months');
        podeExecutar = meses % alerta.intervalo === 0;
        break;

      case 'anual':
        if (!alerta.intervalo) continue;
        const inicioAno = moment(alerta.criado_em || alerta.dataInicio || hoje);
        const anos = moment().diff(inicioAno, 'years');
        podeExecutar = anos % alerta.intervalo === 0;
        break;
    }

    if (podeExecutar) {
      await sendMessageToChat(alerta.mensagem);
      await conn.execute(
        `UPDATE alertas SET executado = COALESCE(executado, 0) + 1 WHERE id = ?`,
        [alerta.id]
      );
    }
  }
} catch (err) {
  console.error('Erro ao executar alerta:', err);
} finally {
  if (conn) conn.release(); 
}
});

app.listen(port, () => {
  console.log(`Bot rodando na porta ${port}`);
});
