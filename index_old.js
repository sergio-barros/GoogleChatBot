import express from 'express';
import bodyParser from 'body-parser';

const app = express();
app.use(bodyParser.json());

// Log de todas as requisições recebidas
app.use((req, res, next) => {
    console.log('Evento recebido:', JSON.stringify(req.body, null, 2));
    next();
});

app.post('/', (req, res) => {
    const { type, message, action, dialogEventType } = req.body;

    // 🔍 Comando via mensagem
    if (type === 'MESSAGE') {
        const fullText = message?.text || '';
        const comando = fullText.replace(/^@\w+\s*/, '').trim().toLowerCase();

        if (comando === 'dialogo') {
            const threadName = message?.thread?.name;

            const resposta = {
                actionResponse: {
                    type: "NEW_MESSAGE"
                },
                cardsV2: [
                    {
                        cardId: 'abrir-dialogo',
                        card: {
                            header: {
                                title: 'Formulário',
                                subtitle: 'Clique no botão para preencher'
                            },
                            sections: [
                                {
                                    widgets: [
                                        {
                                            buttonList: {
                                                buttons: [
                                                    {
                                                        text: 'Abrir Formulário',
                                                        onClick: {
                                                            action: {
                                                                actionMethodName: 'abrir_formulario',
                                                                interaction: 'OPEN_DIALOG'
                                                            }
                                                        }
                                                    }
                                                ]
                                            }
                                        }
                                    ]
                                }
                            ]
                        }
                    }
                ],
                thread: {
                    name: threadName
                }
            };

            console.log("➡️ Resposta enviada ao Google Chat:", JSON.stringify(resposta, null, 2));
            return res.status(200).json(resposta);
        }
    }

    // 🧩 Clique no botão para abrir o diálogo
    if (type === 'CARD_CLICKED' && dialogEventType === 'REQUEST_DIALOG') {
        if (action?.actionMethodName === 'abrir_formulario') {
            const resposta = {
                actionResponse: {
                    type: 'DIALOG',
                    dialogAction: {
                        dialog: {
                            body: {
                                sections: [
                                    {
                                        header: 'Preencha seus dados',
                                        widgets: [
                                            {
                                                textInput: {
                                                    label: 'Nome',
                                                    name: 'nome_usuario',
                                                    type: 'SINGLE_LINE'
                                                }
                                            },
                                            {
                                                textInput: {
                                                    label: 'E-mail',
                                                    name: 'email_usuario',
                                                    type: 'SINGLE_LINE'
                                                }
                                            }
                                        ]
                                    }
                                ]
                            }
                        }
                    }
                }
            };

            console.log("🧾 Enviando estrutura do diálogo:", JSON.stringify(resposta, null, 2));
            return res.status(200).json(resposta);
        }
    }

    // ✅ Submissão do formulário
    if (type === 'CARD_CLICKED' && dialogEventType === 'SUBMIT_DIALOG') {
        const inputs = req.body.common?.formInputs || {};
        const nome = inputs.nome_usuario?.stringInputs?.value?.[0] || 'Desconhecido';
        const email = inputs.email_usuario?.stringInputs?.value?.[0] || 'Não informado';

        const resposta = {
            text: `✅ Obrigado, ${nome}! Recebemos seu e-mail: ${email}.`
        };

        console.log("📨 Resposta após envio do formulário:", resposta);
        return res.status(200).json(resposta);
    }

    // fallback
    res.status(200).send();
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`Bot rodando na porta ${PORT}`);
});
