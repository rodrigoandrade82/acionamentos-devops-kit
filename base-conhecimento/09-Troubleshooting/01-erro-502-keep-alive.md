---
knowledge_type: troubleshooting
status: current
owner: devops
source: internal
historical: false
services: [load-balancer, nodejs]
risk_level: low
review_status: reviewed
---

# Erro 502 intermitente entre load balancer e aplicação

> Nota de demonstração, ligada a um caso fictício.

**Sintoma:** poucos erros 502, sem erro no log da aplicação e sem relação com CPU ou memória.

**Causa comum:** o keep-alive da aplicação é menor que o tempo ocioso do load balancer. A aplicação fecha a conexão
no instante em que o load balancer a reutiliza.

**Diagnóstico:** compare os dois tempos e confira se os 502 não têm requisição correspondente no log da aplicação.

**Solução:** deixe o keep-alive da aplicação maior que o tempo ocioso do load balancer, por exemplo 65 s contra 60 s.

**Validação:** acompanhe a taxa de 502 por pelo menos 24 horas, incluindo o horário de pico.

Origem: `acionamentos/2026-12-07_loja-web_demo-1`
