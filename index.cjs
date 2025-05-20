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
  connectionLimit: 2,
  queueLimit: 0
});

// Função principal de resposta
app.post('/', async (req, res) => {
  console.log("Mensagem recebida:", JSON.stringify(req.body, null, 2));


  const userId = req.body.user?.name;
  const spaceId = req.body.space?.name;
  // const messageText = req.body.message?.text?.toLowerCase().trim() || "";     #Aqui utilizamos o text, o qual inclui todo texto, incluindo a meção do nome do bot.
  const messageText = (req.body.message?.argumentText || '').toLowerCase().trim();

  if (req.body.space?.type === 'ROOM' && req.body.type === 'MESSAGE') {
    const arg = req.body.message?.argumentText?.trim() || '';
    if (arg === '') {
      return res.json({
        text: 'Você mencionou o bot, mas não informou um comando. Use, por exemplo: /ajuda ou /inicio.'
      });
    }
    if (!arg.startsWith('/')) {
      return res.json({
        text: 'Comando inválido. Lembre-se de iniciar com / e mencionar o bot, por exemplo: @Bot Suporte FarmaSESI /ajuda.'
      });
    }
  }

  if (!userId || !spaceId || !messageText) {
    console.log(`UserId ${userId}, SpaceId ${spaceId}, Messagem ${messageText}`);
    if (req.body.type === "CARD_CLICKED") {
      const action = req.body.common?.invokedFunction;

      let resposta = "Não entendi sua escolha.";
      if (action === "contato_plantao") {
        resposta = "📞 O contato do plantão é: (48) 99999-9999";
      } else if (action === "sem_internet") {
        resposta = "🌐 Verifique o modem, cabos de rede ou reinicie o roteador.";
      } else if (action === "queda_energia") {
        resposta = "⚡ Queda de energia identificada. Aguarde a estabilização ou informe ao suporte.";
      }

      return res.json({ text: resposta });
    }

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

    conn.release();

    if (result.length > 0) {
      const respostaBruta = result[0].resposta;

      try {
        const respostaJson = JSON.parse(respostaBruta);

        if (respostaJson.cards) {
          console.log("Respondendo com cards (v1):", JSON.stringify(respostaJson, null, 2));
          return res.json(respostaJson);
        }
      } catch (e) {
        console.error("Erro ao interpretar JSON da resposta:", e.message);
      }

      return res.json({ text: respostaBruta });
    }

    return res.json({ text: "Comando não encontrado." });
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
    const [alertas] = await conn.execute(
      'SELECT * FROM alertas WHERE horario = ?',
      [agora]);
    console.log("Consultou o Banco");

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
          // Data de hoje, normalizada
          const hoje = moment().startOf('day');

          // Data de início (fallback: criação do alerta ou hoje), normalizada
          const inicioSemana = moment(alerta.dataInicio || alerta.criado_em || hoje).startOf('day');

          // Diferença em semanas (float)
          const semanas = hoje.diff(inicioSemana, 'weeks', true);

          // Recupera intervalo e garante fallback para 1 se não for válido
          let intervalo = parseInt(alerta.intervalo);
          if (!intervalo || isNaN(intervalo)) intervalo = 1;

          let restoSemana = semanas % intervalo;
          // Log auxiliar
          console.log("Inicio Semana:", inicioSemana.format('YYYY-MM-DD'),
            "| Semanas:", semanas.toFixed(2),
            "| Intervalo:", intervalo, "Resto:", { restoSemana });

          // Verifica se estamos numa semana que permite execução
          podeExecutar = semanas % intervalo === 0;
          break;
        }
        case 'mensal': {
          if (!alerta.intervalo) continue;

          const hoje = moment().startOf('day');
          const dataInicio = moment(alerta.dataInicio || alerta.criado_em || hoje).startOf('day');
          const intervalo = parseInt(alerta.intervalo) || 1;

          // Diferença total de meses entre hoje e dataInicio
          const meses = hoje.diff(dataInicio, 'months');
          let restoMes = meses % intervalo;
          console.log("Hoje:", hoje.format('YYYY-MM-DD'),
            "| Meses:", meses,
            "| Resto:", restoMes
          );
          // Só prossegue se respeita o intervalo
          if (meses % intervalo !== 0) break;

          // Dia fixo definido na data de início
          const diaFixo = dataInicio.date(); // ex: 31

          // Data alvo: mesmo ano e mês do 'hoje', com o dia fixo
          let dataExecucao = moment(hoje).date(diaFixo);

          // Corrigir se o dia fixo não existe no mês atual
          if (dataExecucao.month() !== hoje.month()) {
            dataExecucao = moment(hoje).endOf('month'); // último dia do mês
          }

          console.log("Hoje:", hoje.format('YYYY-MM-DD'),
            "| Dia fixo:", diaFixo,
            "| Data execução:", dataExecucao.format('YYYY-MM-DD'));

          // Só executa se hoje for exatamente o dia esperado
          podeExecutar = hoje.isSame(dataExecucao, 'day');
          break;
        }
      }

      if (podeExecutar) {
        await sendMessageToChat(alerta.mensagem);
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
  }
});

app.listen(port, () => {
  console.log(`Bot rodando na porta ${port}`);
});