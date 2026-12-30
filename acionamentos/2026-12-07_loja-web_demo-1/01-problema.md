---
modelo: 2
id: 2026-12-07_loja-web_demo-1
topico: loja-web
jira: DEMO-1
jira_url: https://example.com/browse/DEMO-1
jira_relacionados: []
acionado_por: Pessoa Exemplo A
responsavel: Pessoa Exemplo B
situacao: encerrado
categoria: incidente
ambiente: prd
ia: [claude]
custo: nao
aprovacoes: []
monitoramento: nao
retencao: normal
data_abertura: 2026-12-07
data_encerramento: 2026-12-09
---

# Problema

> Caso **fictício**, criado para demonstrar o modelo.

## Resumo

A loja devolvia erros 502 esporádicos, em cerca de 0,4% das requisições, sem relação com pico de uso.

## O que o Jira informa

Clientes relatam falha ao finalizar a compra; a segunda tentativa funciona.

## Impacto

Falhas pontuais no fechamento da compra, em produção.

## Objetivo e critérios de sucesso

- Objetivo: eliminar os erros 502.
- Critério de sucesso: 24 horas sem 502, incluindo o horário de pico.

## Escopo e riscos

- Dentro do escopo: load balancer e API da loja.
- Fora do escopo: banco de dados e meios de pagamento.
- Risco: a mudança reinicia a API.
