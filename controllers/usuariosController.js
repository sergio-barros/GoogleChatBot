const db = require('../db');

exports.cadastrarUsuario = async (req, res) => {
    const { nome, email, senha, admin, status, chatIds } = req.body;

    if (!email || !senha || !nome || !chatIds || !Array.isArray(chatIds)) {
        return res.status(400).json({ erro: 'Campos obrigatórios ausentes ou inválidos' });
    }
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [existe] = await conn.execute('SELECT id FROM usuarios WHERE email = ?', [email]);
        if (existe.length > 0) {
            return res.status(400).json({ erro: 'E-mail já cadastrado' });
        }

        await conn.beginTransaction();

        const [result] = await conn.execute(
            'INSERT INTO usuarios (nome, email, senha, admin, status) VALUES (?, ?, ?, ?, ?)',
            [nome, email, senha, admin, status]
        );

        const usuarioId = result.insertId;

        for (const chatId of chatIds) {
            await conn.execute(
                'INSERT INTO usuarios_espacos (usuario_id, chatId) VALUES (?, ?)',
                [usuarioId, chatId]
            );
        }

        await conn.commit();
        res.status(201).json({ sucesso: true, id: usuarioId });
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

exports.buscarUsuarios = async (req, res) => {
    const termo = req.query.pesquisa || '';
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        // Buscar usuários com senha
        const [usuarios] = await conn.execute(
            `SELECT id, nome, email, senha, admin, status
       FROM usuarios
       WHERE nome LIKE ? OR email LIKE ?
       LIMIT 50`,
            [`%${termo}%`, `%${termo}%`]
        );

        // Buscar chatIds
        const ids = usuarios.map(u => u.id);
        let mapaEspacos = {};
        if (ids.length > 0) {
            const [espacos] = await conn.query(
                `SELECT usuario_id, chatId FROM usuarios_espacos WHERE usuario_id IN (?)`,
                [ids]
            );
            for (const row of espacos) {
                if (!mapaEspacos[row.usuario_id]) mapaEspacos[row.usuario_id] = [];
                mapaEspacos[row.usuario_id].push(row.chatId);
            }
        }

        const resultado = usuarios.map(u => ({
            id: u.id,
            nome: u.nome,
            email: u.email,
            senha: u.senha,
            admin: !!u.admin,
            status: !!u.status,
            chatIds: mapaEspacos[u.id] || []
        }));

        res.json(resultado);
    } catch (err) {
        console.error('Erro ao buscar usuários:', err);
        res.status(500).json({ erro: 'Erro ao buscar usuários' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};

exports.atualizarUsuarios = async (req, res) => {
    const usuarios = req.body;

    if (!Array.isArray(usuarios)) {
        return res.status(400).json({ erro: 'Requisição inválida' });
    }
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        await conn.beginTransaction();

        for (const usuario of usuarios) {
            const { id, nome, email, senha, admin, status, chatIds } = usuario;

            // Atualiza dados básicos
            if (senha && senha.trim() !== '') {
                await conn.execute(
                    'UPDATE usuarios SET nome = ?, email = ?, senha = ?, admin = ?, status = ? WHERE id = ?',
                    [nome, email, senha, admin, status, id]
                );
            } else {
                await conn.execute(
                    'UPDATE usuarios SET nome = ?, email = ?, admin = ?, status = ? WHERE id = ?',
                    [nome, email, admin, status, id]
                );
            }

            // Atualiza espaços
            await conn.execute('DELETE FROM usuarios_espacos WHERE usuario_id = ?', [id]);

            for (const chatId of chatIds) {
                await conn.execute(
                    'INSERT INTO usuarios_espacos (usuario_id, chatId) VALUES (?, ?)',
                    [id, chatId]
                );
            }
        }

        await conn.commit();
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

exports.redefinirSenha = async (req, res) => {
    const { email, novaSenha } = req.body;

    if (!email || !novaSenha) {
        return res.status(400).json({ erro: 'Dados obrigatórios ausentes' });
    }
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        await conn.execute(
            'UPDATE usuarios SET senha = ? WHERE email = ?',
            [novaSenha, email]
        );
        res.json({ sucesso: true });
    } catch (err) {
        console.error('Erro ao redefinir senha:', err);
        res.status(500).json({ erro: 'Erro ao redefinir senha' });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
};



