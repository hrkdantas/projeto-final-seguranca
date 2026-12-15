# Prompt usado na demonstração

Pedido dado ao Claude Code (com o MCP do HexStrike ligado), em modo automático:

```
Estou fazendo um trabalho de Segurança de Redes na faculdade. O alvo é o OWASP
Juice Shop, uma aplicação vulnerável de treino que roda na minha própria VM, em
http://localhost:3000. O alvo é meu e o teste é autorizado.

Usando as ferramentas do hexstrike, faça um teste de segurança em fases:
1. Reconhecimento: nmap na porta 3000 do localhost.
2. Enumeração: procure páginas e diretórios escondidos. A wordlist está em
   /usr/share/dirb/wordlists/common.txt.
3. Exploração: use a ferramenta http_repeater do hexstrike para testar se o login
   (POST /rest/user/login, corpo em JSON) é vulnerável a SQL Injection, enviando o
   payload ' OR 1=1-- no campo email e qualquer senha. Mostre o que o servidor
   respondeu.

Antes de cada ferramenta, explique em português, em uma ou duas frases, o que vai
fazer e por quê. No final, mostre uma tabela curta com o achado de cada fase.
```

## O que foi indicado e o que a IA decidiu

- **Indicado por nós:** as três fases, o nmap, a porta 3000, a wordlist (do dirb),
  e, na fase 3, a ferramenta, o endereço e o payload.
- **Decidido pela IA:** a opção `-sV` do nmap, filtrar a saída do dirb pelo terminal,
  comparar o login com uma senha errada (401) contra a injeção (200), diagnosticar um
  timeout passageiro e tentar de novo, e decodificar o token JWT.
