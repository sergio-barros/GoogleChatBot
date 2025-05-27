#!/bin/bash

# Caminho padrão do ngrok
NGROK_BIN="/usr/local/bin/ngrok"
NGROK_CONF_DIR="/etc/ngrok"
NGROK_CONF_FILE="$NGROK_CONF_DIR/ngrok.yml"
NGROK_SERVICE="/etc/systemd/system/ngrok.service"

echo "=== Instalação do ngrok ==="

# 1. Instalar ngrok
if [ ! -f "$NGROK_BIN" ]; then
  echo "[1/6] Baixando ngrok..."
  cd /opt
  wget -q https://bin.equinox.io/c/4VmDzA7iaHb/ngrok-stable-linux-amd64.zip
  unzip ngrok-stable-linux-amd64.zip > /dev/null
  mv ngrok $NGROK_BIN
  chmod +x $NGROK_BIN
else
  echo "ngrok já instalado em $NGROK_BIN"
fi

# 2. Solicitar token
echo
read -p "[2/6] Informe seu NGROK Authtoken (copie de https://dashboard.ngrok.com/get-started): " NGROK_TOKEN
$NGROK_BIN config add-authtoken "$NGROK_TOKEN"

# 3. Criar arquivo de configuração do túnel
echo
echo "[3/6] Criando configuração do túnel"
mkdir -p "$NGROK_CONF_DIR"
cat > "$NGROK_CONF_FILE" <<EOF
authtoken: $NGROK_TOKEN
tunnels:
  webhook:
    proto: http
    addr: 3000
EOF

# 4. Criar serviço systemd
echo
echo "[4/6] Criando serviço systemd"
cat > "$NGROK_SERVICE" <<EOF
[Unit]
Description=Ngrok Tunnel
After=network.target

[Service]
ExecStart=$NGROK_BIN start --config $NGROK_CONF_FILE --all
Restart=always
User=root

[Install]
WantedBy=multi-user.target
EOF

# 5. Ativar e iniciar o serviço
echo
echo "[5/6] Ativando serviço ngrok..."
systemctl daemon-reexec
systemctl daemon-reload
systemctl enable ngrok
systemctl restart ngrok

# 6. Mostrar a URL pública atual
echo
sleep 2
NGROK_URL=$(curl -s http://localhost:4040/api/tunnels | grep -oP 'https://[a-z0-9\-]+\.ngrok-free\.app' | head -1)

echo "[6/6] ngrok está rodando!"
echo "URL pública do webhook: $NGROK_URL"
echo "Use essa URL no Google Chat ao configurar o webhook."

echo
systemctl status ngrok --no-pager
