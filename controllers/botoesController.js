const db = require('../db');

exports.listarBotoes = async (req, res) => {
    let conn;

    try {
        conn = await db.getConnection();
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
    }
};


exports.cadastrarBotao = async (req, res) => {
    console.log('Recebido:', req.body);
    const { nome, descricao, resposta, chatIds } = req.body;

    if (!Array.isArray(chatIds) || chatIds.length === 0) {
        return res.status(400).json({ erro: 'Informe pelo menos um chatId' });
    }

    if (!resposta || typeof resposta !== 'object') {
        return res.status(400).json({ erro: 'Resposta inválida' });
    }

    let conn;
    try {
        conn = await db.getConnection();
        const query = 'INSERT INTO botoes (nome, descricao, resposta, chatId) VALUES (?, ?, ?, ?)';
        const respostaStr = JSON.stringify(resposta);

        for (const chatId of chatIds) {
            await conn.execute(query, [nome, descricao, respostaStr, chatId]);
        }

        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao salvar botões:', err);
        res.status(500).json({ erro: 'Erro ao salvar botões' });
    } finally {
        conn.release();
    }
};

exports.atualizarBotao = async (req, res) => {
    const { id } = req.params;
    const { nome, descricao, resposta, chatId } = req.body;
    let conn;
    try {
        conn = await db.getConnection();
        await conn.execute(
            'UPDATE botoes SET nome = ?, descricao = ?, resposta = ?, chatId = ? WHERE id = ?',
            [nome, descricao, JSON.stringify(resposta), chatId, id]
        );
        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar botão:', err);
        res.status(500).json({ erro: 'Erro ao atualizar botão' });
    } finally {
        conn.release();
    }
};

exports.excluirBotao = async (req, res) => {
    const { id } = req.params;
    let conn;
    try {
        conn = await db.getConnection();
        await conn.execute('DELETE FROM botoes WHERE id = ?', [id]);
        res.status(200).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao excluir botão:', err);
        res.status(500).json({ erro: 'Erro ao excluir botão' });
    } finally {
        conn.release();
    }
};
