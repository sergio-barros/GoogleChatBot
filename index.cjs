const express = require('express');
const mysql = require('mysql2/promise');
const app = express();
const port = process.env.PORT || 3000;
const db = require('./db');

app.use(express.json());

// Função principal de resposta
app.post('/', async (req, res) => {
  console.log("Mensagem recebida:", JSON.stringify(req.body, null, 2));

  const userId = req.body.user?.name;
  const spaceId = req.body.space?.name?.replace('spaces/', '');
  const local = req.body.space.type;
  const type = req.body.type;
  const messageText = (req.body.message?.argumentText || '').toLowerCase().trim();
  const comando = messageText.startsWith('/') ? messageText.slice(1) : messageText;
  const action = req.body.common?.invokedFunction;
  let conn = await db.getConnection();

  const [espaco] = await conn.execute(
    'SELECT mensagem_padrao FROM espacos WHERE chatId = ?',
    [spaceId]
  );
  const fallback = espaco[0]?.mensagem_padrao || 'Não entendi sua mensagem. Envie /ajuda para começar.';

  if (conn) conn.release();

  try {
    conn = await db.getConnection();
    console.log('[DB] Conexão aberta');
    if (!userId || !spaceId) {
      return res.json({ text: "Não consegui entender sua mensagem." });
    }

    // 🔹 Caso: clique em botão (CARD_CLICKED)
    if (type === 'CARD_CLICKED') {
      /* const usuarioId = req.body.user?.name;
      const espacoId = req.body.space?.name;
      const threadId = req.body.thread?.name;

      const [rows] = await conn.execute(`
    SELECT 1 FROM sessao_usuario
    WHERE usuario_id = ? AND espaco_id = ? AND thread_id = ?
  `, [usuarioId, espacoId, threadId]);
      conn.release();

      if (!rows.length) {
        return res.json({
          text: 'Apenas quem iniciou essa conversa pode interagir com os botões. Para começar, envie @Bot /ajuda.'
        });
      } */

      if (action) {
        console.log('Action:', action);
        const [rows] = await conn.execute(
          'SELECT * FROM respostas WHERE tipo = ? AND gatilho = ? AND chatId = ?',
          ['botao', action, spaceId]
        );

        if (rows.length > 0) {
          const raw = rows[0].resposta;
          try {
            const parsed = JSON.parse(raw);
            if (parsed.cards) return res.json(parsed);
          } catch (_) { }
          return res.json({ text: raw });
        } else {
          return res.json({ text: 'Botão não reconhecido neste espaço ou a ação deste botão não está vinculada a nenhuma respota.' });
        }
      }

      return res.json({ text: 'Interação não reconhecida.' });
    }

    // 🔹 Caso: mensagem do tipo comando (/comando)
    if (type === 'MESSAGE') {
      /* const usuarioId = req.body.user?.name;
      const espacoId = req.body.space?.name;
      const threadId = req.body.thread?.name;

      await conn.execute(`
    REPLACE INTO sessao_usuario (usuario_id, espaco_id, thread_id, atualizado_em)
    VALUES (?, ?, ?, NOW())
  `, [usuarioId, espacoId, threadId]);
      conn.release();

      if (!messageText) {
        return res.json({
          text: 'Você mencionou o bot, mas não informou um comando. Use, por exemplo: /ajuda.'
        });
      } */
      console.log('Local:', local);
      console.log('Mensagem(comando):', comando);
      console.log('Espaço:', spaceId);
      if (!messageText.startsWith('/') && local === 'ROOM') {
        return res.json({
          text: 'Comando inválido. Lembre-se de iniciar com / e mencionar o bot, por exemplo: @Bot /ajuda.'
        });
      }

      const [rows] = await conn.execute(
        'SELECT * FROM respostas WHERE tipo IN (?, ?) AND gatilho = ? AND chatId = ?',
        ['comando', 'botao', comando, spaceId]
      );

      if (rows.length > 0) {
        const raw = rows[0].resposta;
        try {
          const parsed = JSON.parse(raw);
          if (parsed.cards) return res.json(parsed);
        } catch (_) { }
        return res.json({ text: raw });
      }

      return res.json({ text: fallback });
    }

    // 🔹 Qualquer outro tipo: mensagem padrão do espaço
    return res.json({ text: fallback });

  } catch (err) {
    console.error('Erro no bot:', err);
    return res.json({ text: 'Erro interno ao processar sua solicitação.' });
  } finally {
    if (conn) conn.release();
    console.log('[DB] Conexão liberada');
  }
});

const cron = require('node-cron');
const moment = require('moment');
const { sendMessageToChat } = require('./utils/sendMessage');

cron.schedule('* * * * *', async () => {
  const agora = moment().format('HH:mm');
  const hoje = moment().format('YYYY-MM-DD');
  const diaSemana = moment().isoWeekday(); // 1 (segunda) a 7 (domingo)
  let conn
  try {
    conn = await db.getConnection();
    console.log('[DB] Conexão aberta');
    const [alertas] = await conn.execute(
      'SELECT * FROM alertas WHERE horario = ?',
      [agora]);

    for (const alerta of alertas) {
      // Validação de encerramento
      if (alerta.dataFim && moment(hoje).isAfter(alerta.dataFim)) continue;
      if (alerta.dataInicio && moment(hoje).isBefore(alerta.dataInicio)) continue;
      if (alerta.qtdMaxima && alerta.executado >= alerta.qtdMaxima) continue;
      console.log("Foi para o Switch");
      // Validação de recorrência
      let podeExecutar = false;

      switch (alerta.recorrencia) {
        case 'nenhum':
          podeExecutar = alerta.executado === 0;
          break;

        case 'diario':
          podeExecutar = true;
          break;

        case 'semanal': {
          const hoje = moment().startOf('day');
          const diaHoje = hoje.isoWeekday().toString(); // '1' a '7'
          const diasMarcados = alerta.dias_semana ? alerta.dias_semana.split(',') : [];
          const diaMarcadoHoje = diasMarcados.includes(diaHoje);

          // Interrompe se o dia atual não está marcado
          if (!diaMarcadoHoje) {
            podeExecutar = false;
            break;
          }

          let intervalo = parseInt(alerta.intervalo);
          if (!intervalo || isNaN(intervalo)) intervalo = 1;

          const inicio = moment(alerta.dataInicio || alerta.criado_em || hoje).startOf('day');
          const diaSemanaBase = moment(inicio).isoWeekday(); // ex: 2 (terça-feira)

          // 🔄 Ponto chave: encontrar a data do mesmo dia da semana (do criado_em) dentro da semana vigente
          const segundaAtual = moment(hoje).isoWeekday(1); // segunda da semana atual
          const referencia = moment(segundaAtual).add(diaSemanaBase - 1, 'days');

          const semanas = referencia.diff(inicio, 'weeks');
          const resto = semanas % intervalo;

          console.log('Hoje:', diaHoje,
            '| Dias Marcados:', diasMarcados,
            '| Base (criado_em):', inicio.format('YYYY-MM-DD'),
            '| Referência da semana vigente:', referencia.format('YYYY-MM-DD'),
            '| Dif. Semanas:', semanas,
            '| Intervalo:', intervalo,
            '| Resto:', resto,
            '| Pode Executar?', resto === 0);

          podeExecutar = resto === 0;
          break;
        }


        case 'mensal': {
          const hoje = moment().startOf('day');
          const dataInicio = moment(alerta.dataInicio || alerta.criado_em || hoje).startOf('day');
          const intervalo = parseInt(alerta.intervalo);
          if (!intervalo || isNaN(intervalo)) break;

          // Diferença total de meses entre hoje e a data base
          const meses = hoje.diff(dataInicio, 'months');

          if (intervalo === 1) {
            // Executar todo mês, exatamente no dia do dataInicio
            const diaFixo = dataInicio.date();
            let dataExecucao = moment(hoje).date(diaFixo);

            if (dataExecucao.month() !== hoje.month()) {
              dataExecucao = moment(hoje).endOf('month'); // corrige meses com menos dias
            }

            podeExecutar = hoje.isSame(dataExecucao, 'day');
            break;
          }

          // Para intervalo > 1: só prossegue se mês for múltiplo do intervalo
          if (meses % intervalo !== 0) {
            podeExecutar = false;
            break;
          }

          // Encontrar referência mensal vigente com mesmo dia do início
          const diaFixo = dataInicio.date();
          let referencia = moment(hoje).date(diaFixo);

          if (referencia.month() !== hoje.month()) {
            referencia = moment(hoje).endOf('month'); // ex: dia 31 em fevereiro
          }

          console.log('Hoje:', hoje.format('YYYY-MM-DD'),
            '| Intervalo:', intervalo,
            '| Meses desde início:', meses,
            '| Dia fixo:', diaFixo,
            '| Data esperada:', referencia.format('YYYY-MM-DD'));

          podeExecutar = hoje.isSame(referencia, 'day');
          break;
        }

      }

      if (podeExecutar) {
        await sendMessageToChat(alerta.chatId, alerta.mensagem);
        await conn.execute(
          'UPDATE alertas SET executado = COALESCE(executado, 0) + 1 WHERE id = ?',
          [alerta.id]
        );
      }
    }
  } catch (err) {
    console.error('Erro ao executar alerta:', err);
  } finally {
    if (conn) conn.release();
    console.log('[DB] Conexão liberada');
  }
});

app.listen(port, () => {
  console.log(`Bot rodando na porta ${port}`);
});