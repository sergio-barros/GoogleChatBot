const db = require('../db');

exports.listarLogs = async (req, res) => {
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

        let logs;
        if (chatId) {
            if (!chatIds.includes(chatId)) {
                return res.status(403).json({ erro: 'Espaço não autorizado' });
            }

            [logs] = await conn.execute(
                'SELECT * FROM log_respostas WHERE chatId = ? ORDER BY data_hora DESC',
                [chatId]
            );
        } else {
            [logs] = await conn.query(
                'SELECT * FROM log_respostas WHERE chatId IN (?) ORDER BY data_hora DESC',
                [chatIds]
            );
        }

        res.json(logs);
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

