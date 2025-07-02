const db = require('../db');
const mysql = require('mysql2/promise');
const { registrarLog } = require('../utils/logger');

exports.listarRespostas = async (req, res) => {
    const usuarioId = req.user.id;
    const chatId = req.query.chatId;
    let conn;

    try {
        const conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [espacos] = await conn.execute(
            'SELECT chatId FROM usuarios_espacos WHERE usuario_id = ?',
            [usuarioId]
        );

        const chatIds = espacos.map(e => e.chatId);

        if (chatIds.length === 0) {
            return res.json([]);
        }

        let respostas;
        if (chatId) {
            if (!chatIds.includes(chatId)) {
                return res.status(403).json({ erro: 'Espaço não autorizado' });
            }

            [respostas] = await conn.execute(
                'SELECT * FROM respostas WHERE chatId = ?',
                [chatId]
            );
        } else {
            [respostas] = await conn.query(
                'SELECT * FROM respostas WHERE chatId IN (?)',
                [chatIds]
            );
        }
        res.json(respostas);
    } catch (err) {
        console.error('Erro ao listar respostas:', err);
        res.status(500).json({ erro: 'Erro ao listar respostas' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }

};

exports.cadastrarResposta = async (req, res) => {
    const { tipo, gatilho, resposta, chatId } = req.body;
    const usuarioId = req.user.id;
    const usuario = req.user.email || 'desconhecido';
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        if (!chatId) {
            return res.status(400).json({ erro: 'Espaço (chatId) obrigatório' });
        }

        const [verifica] = await conn.execute(
            'SELECT 1 FROM usuarios_espacos WHERE usuario_id = ? AND chatId = ?',
            [usuarioId, chatId]
        );

        if (verifica.length === 0) {
            console.log('ChatId:', chatId);
            return res.status(403).json({ erro: 'Usuário não tem permissão para este espaço' });
        }

        const [result] = await conn.execute(
            'INSERT INTO respostas (tipo, gatilho, resposta, chatId) VALUES ( ?, ?, ?, ?)',
            [tipo, gatilho, resposta || null, chatId]
        );

        const resposta_id = result.insertId;

        await registrarLog({
            usuario,
            acaoLog: 'INSERT',
            resposta_id,
            dados_novos: JSON.stringify({ tipo, gatilho, resposta }),
            chatId
        });

        return res.status(201).json({ id: resposta_id });

    } catch (err) {
        console.error('Erro ao cadastrar resposta:', err);

        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(400).json({
                erro: 'Já existe uma resposta com esse gatilho para este espaço.'
            });
        }

        if (err.code === 'ER_WRONG_VALUE_FOR_TYPE' || err.code === 'ER_TRUNCATED_WRONG_VALUE') {
            return res.status(400).json({
                erro: 'Valor inválido no campo "tipo". Verifique se é um dos tipos aceitos pelo sistema.'
            });
        }

        if (err.code === 'ER_DATA_TOO_LONG') {
            return res.status(400).json({
                erro: 'Algum campo excede o tamanho permitido.'
            });
        }

        return res.status(500).json({ erro: 'Erro ao cadastrar resposta' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.atualizarResposta = async (req, res) => {
    const { id } = req.params;
    const { tipo, gatilho, resposta, chatId } = req.body;
    const usuarioId = req.user.id;
    const usuario = req.user.email || 'desconhecido';
    let conn;

    try {
        const conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        if (!chatId) {
            return res.status(400).json({ erro: 'Espaço (chatId) obrigatório' });
        }
        // Verifica se o chatId pertence ao usuário
        const [verifica] = await conn.execute(
            'SELECT 1 FROM usuarios_espacos WHERE usuario_id = ? AND chatId = ?',
            [usuarioId, chatId]
        );

        if (verifica.length === 0) {
            return res.status(403).json({ erro: 'Usuário não tem permissão para este espaço' });
        }

        // Dados antigos para log
        const [oldData] = await conn.execute('SELECT * FROM respostas WHERE id = ?', [id]);

        // Atualiza a resposta
        await conn.execute(
            'UPDATE respostas SET tipo = ?, gatilho = ?, resposta = ?, chatId = ? WHERE id = ?',
            [tipo, gatilho, resposta, chatId, id]
        );

        await registrarLog({
            usuario,
            acaoLog: 'UPDATE',
            resposta_id: parseInt(id),
            dados_anteriores: JSON.stringify(oldData[0]),
            dados_novos: JSON.stringify({ tipo, gatilho, resposta }),
            chatId
        });

        res.json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao atualizar resposta:', err);

        if (err.code === 'ER_DUP_ENTRY') {
            return res.status(400).json({
                erro: 'Já existe uma resposta com esse gatilho para este espaço.'
            });
        }

        if (err.code === 'ER_WRONG_VALUE_FOR_TYPE' || err.code === 'ER_TRUNCATED_WRONG_VALUE') {
            return res.status(400).json({
                erro: 'Valor inválido no campo "tipo". Verifique se é um dos tipos aceitos pelo sistema.'
            });
        }

        if (err.code === 'ER_DATA_TOO_LONG') {
            return res.status(400).json({
                erro: 'Algum campo excede o tamanho permitido.'
            });
        }

        return res.status(500).json({ erro: 'Erro ao atualizar resposta' });
    }
    finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.excluirResposta = async (req, res) => {
    const { id } = req.params;
    const usuario = req.user.email || 'desconhecido';
    let conn;

    try {
        const conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [oldData] = await conn.execute('SELECT * FROM respostas WHERE id = ?', [id]);
        const chatId = oldData[0]?.chatId || null;

        console.log('Valor Id:', id);
        await conn.execute('DELETE FROM respostas WHERE id = ?', [id]);

        await registrarLog({
            usuario,
            acaoLog: 'DELETE',
            resposta_id: parseInt(id),
            dados_anteriores: JSON.stringify(oldData[0]),
            chatId
        });

        return res.json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao excluir resposta:', err);
        return res.status(500).json({ erro: 'Erro ao excluir resposta' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

