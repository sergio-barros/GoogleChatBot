const db = require('../db');

exports.listarBotoes = async (req, res) => {
    const usuarioId = req.user.id;
    const chatId = req.query.chatId;
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');

        const [espacos] = await conn.execute(
            'SELECT chatId FROM usuarios_espacos WHERE usuario_id = ?',
            [usuarioId]
        );

        const chatIds = espacos.map(e => e.chatId);

        if (chatIds.length === 0) {
            return res.json([]);
        }

        let rows;
        if (chatId) {
            if (!chatIds.includes(chatId)) {
                return res.status(403).json({ erro: 'Espaço não autorizado' });
            }
            [rows] = await conn.execute(
                'SELECT * FROM botoes WHERE chatId = ?',
                [chatId]
            );
        } else {
            [rows] = await conn.query(
                'SELECT * FROM botoes WHERE chatId IN (?)',
                [chatIds]
            );
        }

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
    console.log('Recebido  Cadastrar:', req.body);
    const { nome, descricao, resposta, chatId, acao } = req.body;

    if (!chatId || typeof chatId !== 'string') {
        console.log('Caiu no chatId (cadastrar)');
        return res.status(400).json({ erro: 'Informe um chatId válido' });
    }

    if (!resposta || typeof resposta !== 'object') {
        console.log('Caiu na resposta (cadastrar)');
        return res.status(400).json({ erro: 'Resposta inválida' });
    }

    let conn;
    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const query = 'INSERT INTO botoes (nome, descricao, resposta, chatId, acao) VALUES (?, ?, ?, ?, ?)';
        const respostaStr = JSON.stringify(resposta);

        await conn.execute(query, [nome, descricao, respostaStr, chatId, acao]);

        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao salvar botão (err):', err);
        res.status(500).json({ erro: 'Erro ao salvar botão (500)' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.atualizarBotao = async (req, res) => {
    console.log('Recebido Atualizar:', req.body);
    const { id } = req.params;
    const { nome, descricao, resposta, chatId, acao } = req.body;

    if (!chatId || typeof chatId !== 'string') {
        console.log('Caiu no chatId (atualizar)');
        return res.status(400).json({ erro: 'Informe um chatId válido' });
    }

    if (!resposta || typeof resposta !== 'object') {
        console.log('Caiu na resposta (atualizar)');
        return res.status(400).json({ erro: 'Resposta inválida' });
    }

    let conn;
    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const query = 'UPDATE botoes SET nome = ?, descricao = ?, resposta = ?, chatId = ?, acao = ? WHERE id = ?';
        const respostaStr = JSON.stringify(resposta);

        await conn.execute(query, [nome, descricao, respostaStr, chatId, acao, id]);

        console.log('Passou no atualizarBotao');
        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar botão (err):', err);
        res.status(500).json({ erro: 'Erro ao atualizar botão (500)' });
    } finally {
        if (conn) conn.release();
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

