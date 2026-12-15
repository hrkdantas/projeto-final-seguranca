# HexStrikeAI — teste de invasão comandado por IA

Trabalho final de **Segurança de Redes** — IMD/UFRN
Autores: Herick Bruno Araújo Dantas de Lima · Marcos Tomaz
Professor: Ramon Fontes

## Resumo

Demonstração do **HexStrikeAI**, uma ferramenta de código aberto que deixa um agente de
IA comandar ferramentas reais de segurança ofensiva (nmap, dirb, sqlmap e outras) através
do protocolo MCP. A IA é o **motor** do ataque: escolhe as opções, executa e interpreta os
resultados. O alvo é o **OWASP Juice Shop**, uma aplicação propositalmente vulnerável, de
treino, rodando numa máquina virtual local. Nenhum sistema de terceiros foi testado.

Ferramenta: https://github.com/0x4m4/hexstrike-ai
Alvo: https://github.com/juice-shop/juice-shop

## Como funciona

```
Pedido (português) → Claude Code (a IA decide) → ponte MCP (hexstrike_mcp.py)
→ servidor HexStrike (porta 8888) → ferramenta (nmap, dirb, http_repeater…) → alvo (porta 3000)
```

O resultado volta pelo mesmo caminho; a IA lê, interpreta e decide o próximo passo.

## Como reproduzir

Ambiente: VM Ubuntu/Lubuntu, com internet, Docker e o Juice Shop na porta 3000.

```bash
bash instalar_hexstrike.sh   # instala nmap, dirb, Docker, Juice Shop, HexStrike e Claude Code
```

Depois, em três terminais:

```bash
# 1) servidor do HexStrike
cd ~/hexstrike-ai && source venv/bin/activate && python3 hexstrike_server.py
# 2) alvo
sudo docker run -d --name juiceshop --restart unless-stopped -p 3000:3000 bkimminich/juice-shop
# 3) agente
cd ~/demo-ataque && claude   # colar o prompt de prompt.md
```

## Resultado (SQL Injection confirmada)

| Fase | Ferramenta | Achado |
|---|---|---|
| 1. Reconhecimento | `nmap -sV -p 3000` | Porta 3000 aberta; servidor Node.js/Express. CORS liberado (`*`). |
| 2. Enumeração | `dirb` + common.txt | Diretório `/ftp` exposto (revelado pelo `robots.txt`); erros 500 vazam detalhes internos. |
| 3. Exploração | `http_repeater`, `POST /rest/user/login` | SQL Injection com `' OR 1=1--`: bypass de autenticação, token JWT de administrador sem senha. |

A IA rodou o teste três vezes. Sem indicar a técnica, chegou à mesma falha por caminhos
diferentes (curl, http_repeater, sqlmap), o que também expôs um falso negativo do sqlmap.

## Correções recomendadas

- Login: usar **consultas parametrizadas** (prepared statements) em vez de concatenar a entrada na query SQL.
- Não colocar o **hash da senha** nem o registro completo do usuário dentro do JWT (o Juice Shop usa MD5).
- Fechar o `/ftp` e não anunciar diretórios no `robots.txt`.
- Não expor **stack traces** (erros 500) ao usuário.
- Restringir o **CORS** a origens conhecidas.

## Potencial e limitações

**Potencial:** decide os passos como um pentester, corrige falhas das ferramentas, explica
cada etapa em português e respeita o escopo pedido.

**Limitações:** não repete o mesmo caminho entre execuções; depende de verificação humana;
as ferramentas erram (falso negativo do sqlmap); um scan pesado (dirb) pode sobrecarregar o
alvo; o servidor do HexStrike roda sem senha. Exige conta com acesso aprovado ao programa de
verificação de segurança da Anthropic (CVP) para que o modelo auxilie no uso ofensivo.

## Aviso legal

Teste de invasão só é legal com autorização do dono do sistema. Este trabalho usou apenas um
alvo de treino em VM local. Atacar sistema de terceiros sem autorização por escrito é crime
(art. 154-A do Código Penal).
