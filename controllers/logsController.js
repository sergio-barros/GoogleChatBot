const db = require('../db');

exports.listarLogs = async (req, res) => {
    const usuarioId = req.user.id;
    const chatId = req.query.chatId;
    let conn;

    try {
        conn = await db.getConnection();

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
        console.error('Erro ao listar logs:', err);
        res.status(500).json({ erro: 'Erro ao listar logs' });
    } finally {
        if (conn) conn.release();
    }
};

