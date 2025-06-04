const db = require('../db');

exports.listarBotoes = async (req, res) => {
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const chatId = req.query.chatId;

        if (!chatId) {
            const [rows] = await conn.query('SELECT * FROM botoes');
            return res.json(rows);
        }

        const [rows] = await conn.query('SELECT * FROM botoes WHERE chatId = ?', [chatId]);
        res.json(rows);
    } catch (err) {
        console.error('Erro ao listar botões:', err);
        res.status(500).json({ erro: 'Erro ao listar botões' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};


exports.cadastrarBotao = async (req, res) => {
    console.log('Recebido:', req.body);
    const { nome, descricao, resposta, chatIds, acao } = req.body;

    if (!Array.isArray(chatIds) || chatIds.length === 0) {
        return res.status(400).json({ erro: 'Informe pelo menos um chatId' });
    }

    if (!resposta || typeof resposta !== 'object') {
        return res.status(400).json({ erro: 'Resposta inválida' });
    }

    let conn;
    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const query = 'INSERT INTO botoes (nome, descricao, resposta, chatId, acao) VALUES (?, ?, ?, ?, ?)';
        const respostaStr = JSON.stringify(resposta);

        for (const chatId of chatIds) {
            await conn.execute(query, [nome, descricao, respostaStr, chatId, acao]);
        }

        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao salvar botões:', err);
        res.status(500).json({ erro: 'Erro ao salvar botões' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.atualizarBotao = async (req, res) => {
    const { id } = req.params;
    const { nome, descricao, resposta, chatId, acao } = req.body;
    let conn;
    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        await conn.execute(
            'UPDATE botoes SET nome = ?, descricao = ?, resposta = ?, chatId = ?, acao = ? WHERE id = ?',
            [nome, descricao, JSON.stringify(resposta), chatId, acao, id]
        );
        console.log('Passou no atualizarBotao');
        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar botão:', err);
        res.status(500).json({ erro: 'Erro ao atualizar botão' });
    } finally {
        conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.excluirBotao = async (req, res) => {
    const { id } = req.params;
    let conn;
    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        await conn.execute('DELETE FROM botoes WHERE id = ?', [id]);
        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao excluir botão:', err);
        res.status(500).json({ erro: 'Erro ao excluir botão' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.listarAcoes = async (req, res) => {
    let conn;
    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [rows] = await conn.query('SELECT DISTINCT acao FROM botoes WHERE acao IS NOT NULL AND acao <> \'\'');
        const resultados = rows.map(r => r.acao);
        res.json(resultados);
    } catch (e) {
        console.error('Erro ao buscar ações dos botões:', e);
        res.status(500).json({ erro: 'Erro ao buscar ações' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

