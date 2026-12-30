# Retomada

Checkpoint contínuo. Atualize a cada etapa relevante, mudança de hipótese, bloqueio, decisão
humana ou encerramento. Quem retomar o acionamento começa por aqui.

## Identificação

- Acionamento: 2026-12-07_loja-web_demo-1
- Task Jira: DEMO-1
- Data de abertura: 2026-12-07
- Tópico: loja-web

## Estado

- Situação: encerrado
- STATUS_INTERNO: DONE
- HUMAN_ACTION_REQUIRED: NONE
- ENCERRAMENTO_APROVADO: SIM

## Objetivo atual

Concluído.

## Estado atual

Resolvido e validado em produção.

## Última ação concluída

24 horas de acompanhamento sem erro 502.

## Validações executadas

Teste de carga em homologação e medição em produção (`06-validacao.md`).

## Alterações realizadas

`keepAliveTimeout` da API de 5 s para 65 s.

## Alterações live

ALTERAÇÕES_LIVE: ajuste publicado em 2026-12-08, com aprovação da Pessoa Exemplo B.

## Registro de IA

Cada IA que atuar no acionamento acrescenta uma linha. Outra IA além de Codex e Claude também
se identifica aqui.

| Data | Ferramenta | Modelo | Escopo da sessão | Arquivos tocados |
|---|---|---|---|---|
| 2026-12-07 | claude | não informado | bootstrap do acionamento | 01 a 11 |
| 2026-12-08 | claude | não informado | análise e proposta de correção | 03 a 05 |

## Jira

- Escrita de volta no Jira: nenhuma.

## Monitoramento

Preencha se o acionamento exigir acompanhamento por 30 dias ou mais (e marque
`monitoramento: sim` no frontmatter do `01-problema.md`). O alerta leva só um ponteiro
(chave Jira e nome da checagem), nunca dados do ambiente.

| Campo | Valor |
|---|---|
| O que monitorar | não aplicável |
| Critério de alerta | não aplicável |
| Janela | não aplicável |
| Responsável | não aplicável |
| Canal do alerta | não aplicável |
| Data final | não aplicável |

## Git, branch e PR

- Não aplicável: caso fictício.

## Riscos

- Novo serviço publicado com o valor padrão (tratado no DEMO-3).

## Pendências

- Nenhuma.

## Bloqueios

- Nenhum.

## Decisões humanas pendentes

- Nenhuma.

## Próximo passo exato

Nenhum.

## Ponto exato de retomada

Caso encerrado.

## Encerramento

- Aprovado por: Pessoa Exemplo B
- Data: 2026-12-09
- Anexos fora da allowlist enviados à quarentena: nenhum
- Promovido à base: `base-conhecimento/09-Troubleshooting/01-erro-502-keep-alive.md`

## Restrições

- Não inventar dados.
- Não executar alterações live sem autorização.
- Não registrar secrets ou valores sensíveis.

## Prompt de retomada

Leia este arquivo, confirme o estado atual do Git e continue somente do próximo passo
registrado. Não assuma que o estado registrado ainda é o real: confirme antes de agir.
