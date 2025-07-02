const db = require('../db');

exports.listarAlertas = async (req, res) => {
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

        let alertas;
        if (chatId) {
            if (!chatIds.includes(chatId)) {
                return res.status(403).json({ erro: 'Espaço não autorizado' });
            }

            [alertas] = await conn.execute(
                'SELECT * FROM alertas WHERE chatId = ?',
                [chatId]
            );
        } else {
            [alertas] = await conn.query(
                'SELECT * FROM alertas WHERE chatId IN (?)',
                [chatIds]
            );
        }

        res.json(alertas);
    } catch (err) {
        console.error('Erro ao listar alertas:', err);
        res.status(500).json({ erro: 'Erro ao listar alertas' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.cadastrarAlerta = async (req, res) => {
    let conn;

    const {
        mensagem, horario, recorrencia, intervalo, data_fim,
        qtd_maxima, dataInicio, dias_semana, chatId
    } = req.body;

    const usuarioId = req.user.id;

    if (!chatId) {
        return res.status(400).json({ erro: 'Espaço (chatId) obrigatório' });
    }

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [verifica] = await conn.execute(
            'SELECT 1 FROM usuarios_espacos WHERE usuario_id = ? AND chatId = ?',
            [usuarioId, chatId]
        );

        if (verifica.length === 0) {
            console.log('ChatId:', chatId);
            console.log('Usuário:', usuarioId);
            return res.status(403).json({ erro: 'Usuário não tem permissão para este espaço' });
        }

        // Insere alerta
        await conn.execute(
            `INSERT INTO alertas 
        (mensagem, horario, recorrencia, intervalo, data_fim, qtd_maxima, dataInicio, dias_semana, chatId) 
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [mensagem, horario, recorrencia ?? null, intervalo ?? null, data_fim ?? null, qtd_maxima ?? null, dataInicio ?? null, dias_semana ?? null, chatId]
        );
        res.status(201).json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar resposta:', err);

        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(400).json({
                erro: 'Registro já existe.'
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

        return res.status(500).json({ erro: 'Erro ao atualizar resposta' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.atualizarAlerta = async (req, res) => {
    let conn;
    const { id } = req.params;
    const {
        mensagem, horario, recorrencia, intervalo, dataInicio,
        data_fim, qtd_maxima, dias_semana, chatId
    } = req.body;

    const usuarioId = req.user.id;

    if (!chatId) {
        return res.status(400).json({ erro: 'Espaço (chatId) obrigatório' });
    }

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [verifica] = await conn.execute(
            'SELECT 1 FROM usuarios_espacos WHERE usuario_id = ? AND chatId = ?',
            [usuarioId, chatId]
        );

        if (verifica.length === 0) {
            return res.status(403).json({ erro: 'Usuário não tem permissão para este espaço' });
        }

        await conn.execute(
            `UPDATE alertas SET
        mensagem = ?, horario = ?, recorrencia = ?, intervalo = ?, 
        dataInicio = ?, data_fim = ?, qtd_maxima = ?, dias_semana = ?, chatId = ?, executado = 0
       WHERE id = ?`,
            [
                mensagem, horario, recorrencia, intervalo || null,
                dataInicio || null, data_fim || null, qtd_maxima || null,
                dias_semana || null, chatId, id
            ]
        );

        res.json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar resposta:', err);

        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(400).json({
                erro: 'Registro já existe.'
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

        return res.status(500).json({ erro: 'Erro ao atualizar resposta' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.excluirAlerta = async (req, res) => {
    let conn;
    const { id } = req.params;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        await conn.execute('DELETE FROM alertas WHERE id = ?', [id]);
        return res.json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao excluir alerta:', err);
        return res.status(500).json({ erro: 'Erro ao excluir alerta' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};
