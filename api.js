const express = require('express');
const cors = require('cors');
const app = express();
const port = 3001;
const db = require('./db');
const mysql = require('mysql2/promise');
const router = express.Router();
const botoesController = require('./controllers/botoesController');

// Middleware
app.use(cors());
app.use(express.json());
app.use(router);

// Importação de controllers
const usuariosController = require('./controllers/usuariosController');
const espacosController = require('./controllers/espacosController');
const respostasController = require('./controllers/respostasController');
const alertasController = require('./controllers/alertasController');
const logsController = require('./controllers/logsController');

// Middleware simulado de autenticação (substituir futuramente)
app.use(async (req, res, next) => {
    const email = req.headers['x-user-email'] || 'admin@example.com';
    let userId = null;

    try {
        const conn = await db.getConnection();
        const [rows] = await conn.execute(
            'SELECT id FROM usuarios WHERE email = ? LIMIT 1',
            [email]
        );
        if (rows.length > 0) userId = rows[0].id;
        conn.release();
    } catch (err) {
        console.error('Erro ao identificar usuário:', err);
    }

    req.user = { id: userId, email };
    next();
});

// Rota de login (mantida inline por enquanto)
app.post('/login', async (req, res) => {
    const { email, senha } = req.body;
    let conn;

    try {
        conn = await db.getConnection();
        console.log('[DB] Conexão aberta');
        const [rows] = await conn.execute(
            'SELECT * FROM usuarios WHERE email = ? AND senha = ?',
            [email, senha]
        );

        if (rows.length > 0) {
            const usuario = rows[0];

            if (usuario.status === 0) {
                return res.json({
                    success: false,
                    motivo: 'inativo'
                });
            }

            const senhaPadrao = usuario.senha === '123456';

            return res.json({
                success: true,
                nome: usuario.nome,
                admin: usuario.admin,
                senhaPadrao
            });
        }

        return res.json({ success: false });
    } catch (err) {
        console.error('Erro no login:', err);
        return res.status(500).json({
            success: false,
            erro: 'Erro interno no servidor'
        });
    } finally {
        if (conn) conn.release();
        console.log('[DB] Conexão liberada');
    }
});

// Rotas de usuários
app.post('/usuarios', usuariosController.cadastrarUsuario);
app.get('/usuarios', usuariosController.buscarUsuarios);
app.put('/usuarios', usuariosController.atualizarUsuarios);
app.put('/usuarios/redefinir-senha', usuariosController.redefinirSenha);

// Rotas de espaços
app.post('/espacos', espacosController.criarEspaco);
app.get('/espacos', espacosController.buscarEspacos);
app.get('/espacos-do-usuario', espacosController.buscarEspacosDoUsuario);
app.put('/espacos/:id', espacosController.atualizarEspaco);

// Rotas de respostas
app.get('/respostas', respostasController.listarRespostas);
app.post('/respostas', respostasController.cadastrarResposta);
app.put('/respostas/:id', respostasController.atualizarResposta);
app.delete('/respostas/:id', respostasController.excluirResposta);

// Rotas de alertas
app.get('/alertas', alertasController.listarAlertas);
app.post('/alertas', alertasController.cadastrarAlerta);
app.put('/alertas/:id', alertasController.atualizarAlerta);
app.delete('/alertas/:id', alertasController.excluirAlerta);

// Rotas de logs
app.get('/logs', logsController.listarLogs);

// Rotas de botoes
app.get('/botoes', botoesController.listarBotoes);
app.post('/botoes', botoesController.cadastrarBotao);
app.put('/botoes/:id', botoesController.atualizarBotao);
app.delete('/botoes/:id', botoesController.excluirBotao);
router.get('/botoes/acoes', botoesController.listarAcoes);

// Inicialização da API
app.listen(port, () => {
    console.log(`API REST rodando na porta ${port}`);
});