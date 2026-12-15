#!/usr/bin/env bash
# Plano B do trabalho final de Segurança de Redes (HexStrike + Juice Shop + Claude Code)
# Monta o ambiente do zero numa VM Ubuntu/Lubuntu (20.04, 22.04 ou 24.04) com internet.
# Uso:  bash instalar_hexstrike.sh      (NÃO use sudo na frente; ele pede a senha quando precisa)

set -u
VERDE='\033[1;32m'; AMARELO='\033[1;33m'; VERMELHO='\033[1;31m'; NORMAL='\033[0m'
passo() { echo -e "\n${AMARELO}==> $1${NORMAL}"; }
ok()    { echo -e "${VERDE}OK: $1${NORMAL}"; }
erro()  { echo -e "${VERMELHO}ERRO: $1${NORMAL}"; }

if [ "$(id -u)" -eq 0 ]; then erro "Rode sem sudo: bash instalar_hexstrike.sh"; exit 1; fi

passo "1/8 Testando a internet (sem ela, nada funciona)"
if curl -sI --max-time 10 https://api.anthropic.com >/dev/null; then ok "internet e Anthropic acessíveis"
else erro "sem acesso a api.anthropic.com. Ligue a ancoragem USB do celular e rode de novo."; exit 1; fi

passo "2/8 Instalando nmap, dirb, curl, git, jq e Docker (apt)"
sudo dpkg --configure -a
sudo apt-get update -y
sudo apt-get install -y nmap dirb curl git jq python3-venv python3-pip docker.io \
  && ok "pacotes instalados" || { erro "o apt falhou; tente: sudo apt-get -f install"; exit 1; }
[ -f /usr/share/dirb/wordlists/common.txt ] && ok "wordlist do dirb presente" || erro "wordlist do dirb não encontrada"

passo "3/8 Ligando o Docker e subindo o Juice Shop na porta 3000"
sudo systemctl enable --now docker
if sudo docker ps -a --format '{{.Names}}' | grep -qx juiceshop; then
  sudo docker start juiceshop >/dev/null
else
  sudo docker run -d --name juiceshop --restart unless-stopped -p 3000:3000 bkimminich/juice-shop
fi
for i in $(seq 1 30); do curl -s -o /dev/null http://localhost:3000 && break; sleep 3; done
curl -s -o /dev/null -w "%{http_code}" http://localhost:3000 | grep -q 200 && ok "Juice Shop respondendo em http://localhost:3000" || erro "Juice Shop ainda não respondeu (confira: sudo docker ps)"

passo "4/8 Baixando o HexStrike"
cd ~
[ -d ~/hexstrike-ai ] || git clone --depth 1 https://github.com/0x4m4/hexstrike-ai.git
[ -f ~/hexstrike-ai/hexstrike_server.py ] && ok "HexStrike em ~/hexstrike-ai" || { erro "não baixou o HexStrike"; exit 1; }

passo "5/8 Criando o ambiente Python (precisa de Python 3.10 ou mais novo)"
cd ~/hexstrike-ai
PYOK=$(python3 -c 'import sys; print(int(sys.version_info >= (3,10)))')
if [ "$PYOK" = "1" ]; then
  python3 -m venv venv
else
  echo "Python do sistema é antigo; baixando um Python 3.12 só para o HexStrike (uv)"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
  uv venv --python 3.12 venv && venv/bin/python -m ensurepip >/dev/null 2>&1
fi
venv/bin/python -m pip install --upgrade pip >/dev/null
venv/bin/python -m pip install "flask>=2.3,<4" "requests>=2.31,<3" "psutil>=5.9,<6" "fastmcp>=0.2,<1" \
  "beautifulsoup4>=4.12,<5" "selenium>=4.15,<5" "aiohttp>=3.8,<4" "mitmproxy>=9,<11" \
  && ok "bibliotecas do HexStrike instaladas" || { erro "pip falhou"; exit 1; }

passo "6/8 Instalando o Claude Code"
curl -fsSL https://claude.ai/install.sh | bash
grep -q 'HOME/.local/bin' ~/.bashrc || echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
export PATH="$HOME/.local/bin:$PATH"
command -v claude >/dev/null && ok "claude $(claude --version 2>/dev/null)" || { erro "claude não encontrado"; exit 1; }

passo "7/8 Ligando o HexStrike ao Claude Code (MCP)"
claude mcp remove -s user hexstrike >/dev/null 2>&1
claude mcp add -s user hexstrike -- ~/hexstrike-ai/venv/bin/python3 ~/hexstrike-ai/hexstrike_mcp.py --server http://localhost:8888 \
  && ok "MCP hexstrike adicionado"
mkdir -p ~/demo-ataque

passo "8/8 Testando o servidor do HexStrike por 15 segundos"
cd ~/hexstrike-ai
timeout 15 venv/bin/python3 hexstrike_server.py --port 8888 >/tmp/hs-teste.log 2>&1 &
sleep 10
curl -s http://localhost:8888/health | grep -qi healthy && ok "servidor do HexStrike funcionando" || erro "servidor não respondeu; veja /tmp/hs-teste.log"
wait 2>/dev/null

echo -e "\n${VERDE}Pronto. Agora, em 3 abas do terminal:${NORMAL}
  Aba 1:  cd ~/hexstrike-ai && source venv/bin/activate && python3 hexstrike_server.py
  Aba 2:  sudo docker ps     (juiceshop tem que estar Up)
  Aba 3:  cd ~/demo-ataque && claude
          -> faça o login (código no e-mail da conta) e confira /mcp (hexstrike com ✔)
          -> em /mcp, desligue os conectores do claude.ai que aparecerem"
