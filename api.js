const express = require('express');
const mysql = require('mysql2/promise');
const cors = require('cors');
const app = express();
const port = 3001;

app.use(cors());
app.use(express.json());

const dbConfig = {
  host: 'localhost',
  user: 'root', //'user_aplicacao',
  password: 'Str21ong24@1', //'G3f@n',
  database: 'botSuporte',
  port: 3306
};

// Rota de login
app.post('/login', async (req, res) => {
    const { email, senha } = req.body;
    const conn = await mysql.createConnection(dbConfig);
    const [rows] = await conn.execute(
      'SELECT * FROM usuarios WHERE email = ? AND senha = ?',
      [email, senha]
    );
    await conn.end();
  
    if (rows.length > 0) {
      res.json({ success: true, nome: rows[0].nome });
    } else {
      res.json({ success: false });
    }
  });  

// Rota Logs
app.get('/logs', async (req, res) => {
    const conn = await mysql.createConnection(dbConfig);
    const [rows] = await conn.execute('SELECT * FROM log_respostas ORDER BY data_hora DESC');
    await conn.end();
    res.json(rows);
  });  

// Função registrarLog
async function registrarLog({ usuario, acao, resposta_id = null, dados_anteriores = null, dados_novos = null }) {
    const conn = await mysql.createConnection(dbConfig);
    await conn.execute(
      `INSERT INTO log_respostas (usuario, acao, resposta_id, dados_anteriores, dados_novos)
       VALUES (?, ?, ?, ?, ?)`,
      [usuario, acao, resposta_id, dados_anteriores, dados_novos]
    );
    await conn.end();
  }  

// GET - Listar todas as respostas
app.get('/respostas', async (req, res) => {
  const conn = await mysql.createConnection(dbConfig);
  const [rows] = await conn.execute('SELECT * FROM respostas');
  await conn.end();
  res.json(rows);
});

// POST - Criar nova resposta
app.post('/respostas', async (req, res) => {
    const { tipo, gatilho, resposta, proximo } = req.body;
    const usuario = req.headers['x-user-email'] || 'desconhecido';
  
    const conn = await mysql.createConnection(dbConfig);
    const [result] = await conn.execute(
      'INSERT INTO respostas (tipo, gatilho, resposta, proximo) VALUES (?, ?, ?, ?)',
      [tipo, gatilho, resposta, proximo || null]
    );
    const resposta_id = result.insertId;
    await conn.end();
  
    await registrarLog({
      usuario,
      acao: 'INSERT',
      resposta_id,
      dados_novos: JSON.stringify({ tipo, gatilho, resposta, proximo })
    });
  
    res.json({ id: resposta_id });
  });
  
// PUT - Atualizar resposta existente
app.put('/respostas/:id', async (req, res) => {
    const { id } = req.params;
    const { tipo, gatilho, resposta, proximo } = req.body;
    const usuario = req.headers['x-user-email'] || 'desconhecido';
  
    const conn = await mysql.createConnection(dbConfig);
    const [oldData] = await conn.execute('SELECT * FROM respostas WHERE id = ?', [id]);
  
    await conn.execute(
      'UPDATE respostas SET tipo = ?, gatilho = ?, resposta = ?, proximo = ? WHERE id = ?',
      [tipo, gatilho, resposta, proximo || null, id]
    );
    await conn.end();
  
    await registrarLog({
      usuario,
      acao: 'UPDATE',
      resposta_id: parseInt(id),
      dados_anteriores: JSON.stringify(oldData[0]),
      dados_novos: JSON.stringify({ tipo, gatilho, resposta, proximo })
    });
  
    res.sendStatus(200);
  });  

// DELETE - Excluir resposta
app.delete('/respostas/:id', async (req, res) => {
    const { id } = req.params;
    const usuario = req.headers['x-user-email'] || 'desconhecido';
  
    const conn = await mysql.createConnection(dbConfig);
    const [oldData] = await conn.execute('SELECT * FROM respostas WHERE id = ?', [id]);
  
    await conn.execute('DELETE FROM respostas WHERE id = ?', [id]);
    await conn.end();
  
    await registrarLog({
      usuario,
      acao: 'DELETE',
      resposta_id: parseInt(id),
      dados_anteriores: JSON.stringify(oldData[0])
    });
  
    res.sendStatus(200);
  });  

// Rota Usuarios
app.post('/usuarios', async (req, res) => {
    const { email, senha, nome } = req.body;
  
    const conn = await mysql.createConnection(dbConfig);
  
    const [existe] = await conn.execute(
      'SELECT id FROM usuarios WHERE email = ?',
      [email]
    );
  
    if (existe.length > 0) {
      await conn.end();
      return res.status(400).json({ erro: 'E-mail já cadastrado' });
    }

    if (email == '' || senha == '' || nome == '') {
      await conn.end();
      return res.status(400).json({ erro: 'Todos os campos devem ser preenchidos' });
    }
  
    await conn.execute(
      'INSERT INTO usuarios (email, senha, nome) VALUES (?, ?, ?)',
      [email, senha, nome]
    );
  
    await conn.end();
    res.json({ sucesso: true });
  });  

  // ROTA: Listar alertas
app.get('/alertas', async (req, res) => {
  const conn = await mysql.createConnection(dbConfig);
  const [rows] = await conn.execute('SELECT * FROM alertas');
  await conn.end();
  res.json(rows);
});

// ROTA: Adicionar novo alerta
app.post('/alertas', async (req, res) => {
  const {
    mensagem, horario, recorrencia,
    intervalo, dataInicio, dataFim, qtdMaxima, dias_semana 
  } = req.body;
  
  const values = [
    mensagem,
    horario,
    recorrencia,
    intervalo ?? null,
    dataInicio ?? null,
    dataFim ?? null,
    qtdMaxima ?? null,
    dias_semana  ?? null,
  ];
  console.log('Valores recebidos no req.body:', {
    mensagem, horario, recorrencia,
    intervalo, dataInicio, dataFim, qtdMaxima, dias_semana 
  });
  try {
    const conn = await mysql.createConnection(dbConfig);
    await conn.execute(`
      INSERT INTO alertas 
        (mensagem, horario, recorrencia, intervalo, dataInicio, data_fim, qtd_maxima, dias_semana)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `, values);
    await conn.end();
    res.json({ success: true });
  } catch (err) {
    console.error('Erro ao adicionar alerta:', err);
    res.status(500).json({ success: false, error: 'Erro ao adicionar alerta' });
  }
});

// ROTA: Atualizar alerta
app.put('/alertas/:id', async (req, res) => {
  const { id } = req.params;
  const {
    mensagem, horario, recorrencia,
    intervalo, dataInicio, dataFim, qtdMaxima, dias_semana 
  } = req.body;
console.log('Valores recebidos no req.body:', {
    mensagem, horario, recorrencia,
    intervalo, dataInicio, dataFim, qtdMaxima, dias_semana 
  });
  try {
    const conn = await mysql.createConnection(dbConfig);
    await conn.execute(`
      UPDATE alertas SET 
        mensagem = ?, horario = ?, recorrencia = ?, 
        intervalo = ?, dataInicio = ?, data_fim = ?, qtd_maxima = ?, dias_semana = ?, executado = 0
      WHERE id = ?
    `, [
      mensagem,
      horario,
      recorrencia,
      intervalo ?? null,
      dataInicio ?? null,
      dataFim ?? null,
      qtdMaxima ?? null,
      dias_semana ?? null,
      id
    ]);
    await conn.end();
    res.json({ success: true });
  } catch (err) {
    console.error('Erro ao atualizar alerta:', err);
    res.status(500).json({ success: false, error: 'Erro ao atualizar alerta' });
  }
});

// ROTA: Excluir alerta
app.delete('/alertas/:id', async (req, res) => {
  const { id } = req.params;
  const conn = await mysql.createConnection(dbConfig);
  await conn.execute('DELETE FROM alertas WHERE id = ?', [id]);
  await conn.end();
  res.json({ success: true });
});

app.listen(port, () => {
  console.log(`API REST rodando na porta ${port}`);
});
