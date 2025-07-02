const db = require('../db');

exports.criarEspaco = async (req, res) => {
    const { chatId, chatDesc, webhookUrl, mensagem_padrao } = req.body;
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        await conn.execute(
            'INSERT INTO espacos (chatId, chatDesc, webhookUrl, mensagem_padrao) VALUES (?, ?, ?, ?)',
            [chatId, chatDesc, webhookUrl, mensagem_padrao]
        );
        res.status(201).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar resposta:', err);

        if (err.code === 'ER_WRONG_VALUE_FOR_TYPE' || err.code === 'ER_TRUNCATED_WRONG_VALUE') {
            return res.status(400).json({
                erro: 'Valor inválido.'
            });
        }

        if (err.code === 'ER_DATA_TOO_LONG') {
            return res.status(400).json({
                erro: 'Algum campo excede o tamanho permitido.'
            });
        }
        console.error('Erro ao criar espaço:', err);
        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(400).json({
                success: false,
                motivo: 'duplicado',
                campo: 'chatId',
                mensagem: 'Já existe um espaço cadastrado com esse Chat ID.',
            });
        }

        // Outros erros genéricos
        return res.status(500).json({
            success: false,
            mensagem: 'Erro interno ao cadastrar espaço',
        });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.buscarEspacos = async (req, res) => {
    const termo = req.query.pesquisa || '';
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [espacos] = await conn.execute(
            `SELECT id, chatId, chatDesc, webhookUrl, mensagem_padrao
             FROM espacos
             WHERE chatId LIKE ? OR chatDesc LIKE ?
             LIMIT 20`,
            [`%${termo}%`, `%${termo}%`]
        );
        res.json(espacos);
    } catch (err) {
        console.error('Erro ao buscar espaços:', err);
        res.status(500).json({ erro: 'Erro ao buscar espaços' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.buscarEspacosDoUsuario = async (req, res) => {
    const usuarioId = req.user.id;
    let conn;

    if (!usuarioId) {
        console.log('usuarioId falso');
        return res.status(401).json({ erro: 'Usuário não autenticado' });
    }

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [espacos] = await conn.execute(
            `SELECT e.chatId, e.chatDesc
       FROM usuarios_espacos ue
       JOIN espacos e ON ue.chatId = e.chatId
       WHERE ue.usuario_id = ?`,
            [usuarioId]
        );
        console.log('usuarioId Verdadeiro');
        res.json(espacos);
    } catch (err) {
        console.error('Erro ao buscar espaços do usuário:', err);
        res.status(500).json({ erro: 'Erro ao buscar espaços' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.atualizarEspaco = async (req, res) => {
    const { id } = req.params;
    const { chatId, chatDesc, webhookUrl, mensagem_padrao } = req.body;
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        await conn.execute(
            'UPDATE espacos SET chatId = ?, chatDesc = ?, webhookUrl = ?, mensagem_padrao = ? WHERE id = ?',
            [chatId, chatDesc, webhookUrl, mensagem_padrao, id]
        );
        res.json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar espaço:', err);

        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(400).json({
                erro: 'Já existe um espaço cadastrado com esse Chat ID.'
            });
        }

        if (err.code === 'ER_WRONG_VALUE_FOR_TYPE' || err.code === 'ER_TRUNCATED_WRONG_VALUE') {
            return res.status(400).json({
                erro: 'Valor inválido.'
            });
        }

        if (err.code === 'ER_DATA_TOO_LONG') {
            return res.status(400).json({
                erro: 'Algum campo excede o tamanho permitido.'
            });
        }

        return res.status(500).json({ erro: 'Erro ao atualizar espaço' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};