const axios = require('axios');

// URL do Webhook do Chat
//const WEBHOOK_URL = 'https://chat.googleapis.com/v1/spaces/AAAAFrXbU2g/messages?key=AIzaSyDdI0hCZtE6vySjMm-WEfRq3CPzqKqqsHI&token=CpQCniJWssceX35AaMgQ1uMc-7LCBwMQ3_zdIwT1cfU'; //farmacias
const WEBHOOK_URL = 'https://chat.googleapis.com/v1/spaces/AAAAd8lgws0/messages?key=AIzaSyDdI0hCZtE6vySjMm-WEfRq3CPzqKqqsHI&token=l_MYcQdGGDgU1U7e1M379LsJUibEdLhJhFzHoltmcus'; //note

async function sendMessageToChat(text) {
  const payload = { text };

  try {
    const response = await axios.post(WEBHOOK_URL, payload);
    console.log('Mensagem enviada:', response.data);
  } catch (error) {
    console.error('Erro ao enviar mensagem ao Chat:', error.response?.data || error.message);
  }
}

module.exports = { sendMessageToChat };
