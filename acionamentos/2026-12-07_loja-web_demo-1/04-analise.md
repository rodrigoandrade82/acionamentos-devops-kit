# Análise

## Causa raiz

A API fechava conexões ociosas após 5 segundos, mas o load balancer as considerava válidas por 60. Quando ele
reutilizava uma conexão recém-fechada, o cliente recebia 502.

## Hipóteses descartadas

| Hipótese | Motivo do descarte |
|---|---|
| Falta de CPU ou memória | Uso baixo no momento dos erros |
| Erro no código da API | A requisição não chegava à API |

## Revisões

| Data | Quem revisou | O que mudou |
|---|---|---|
| 2026-12-08 | Pessoa Exemplo B | Confirmou a causa em homologação |

## Casos parecidos

- Termos buscados: `502`, `load balancer`, `keep-alive`
- O que foi encontrado: nada parecido na data da análise; o aprendizado virou [nota da base](../../base-conhecimento/09-Troubleshooting/01-erro-502-keep-alive.md)
- A solução anterior ainda vale? O que mudou: não se aplica
