# Retomada

Checkpoint contínuo. Atualize a cada etapa relevante, mudança de hipótese, bloqueio, decisão
humana ou encerramento. Quem retomar o acionamento começa por aqui.

## Identificação

- Acionamento: {{ID}}
- Task Jira: {{JIRA}}
- Data de abertura: {{DATA}}
- Tópico: {{TOPICO}}

## Estado

- Situação: aberto
- STATUS_INTERNO: IN_PROGRESS
- HUMAN_ACTION_REQUIRED: NONE
- ENCERRAMENTO_APROVADO: NAO

## Objetivo atual

Não identificado.

## Estado atual

Não identificado.

## Última ação concluída

Não identificado.

## Validações executadas

Não identificado.

## Alterações realizadas

Não identificado.

## Alterações live

ALTERAÇÕES_LIVE: NENHUMA

## Registro de IA

Cada IA que atuar no acionamento acrescenta uma linha. Outra IA além de Codex e Claude também
se identifica aqui.

| Data | Ferramenta | Modelo | Escopo da sessão | Arquivos tocados |
|---|---|---|---|---|
| {{DATA}} | {{IA_PRIMEIRA}} | não identificado | bootstrap do acionamento | 01 a 11 |

## Jira

- Última sincronização com o Jira: não identificado
- Escrita de volta no Jira (comentário ou link): só com aprovação humana; registre aqui.
- Decisão sobre tasks vinculadas (IA + humano): não identificado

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

- Branch: não identificado
- Commit: não identificado
- PR: não identificado
- Runs: não identificado

## Riscos

- Não identificado.

## Pendências

- Não identificado.

## Bloqueios

- Não identificado.

## Decisões humanas pendentes

Só o que está em aberto. Havendo item aqui, o `HUMAN_ACTION_REQUIRED` do topo diz o que se espera e de quem, em vez de
`NONE`. Decisão tomada sai da lista, fica riscada ou começa por `Decidido`.

- Não identificado.

## Próximo passo exato

Não identificado.

## Ponto exato de retomada

Não identificado.

## Encerramento

- Aprovado por: não identificado
- Data: não identificado
- Anexos fora da allowlist enviados à quarentena: não identificado
- Motivo da retenção estendida (se `retencao: estendida`): não aplicável

## Restrições

- Não inventar dados.
- Não executar alterações live sem autorização.
- Não registrar secrets ou valores sensíveis.

## Prompt de retomada

Leia este arquivo, confirme o estado atual do Git e continue somente do próximo passo
registrado. Não assuma que o estado registrado ainda é o real: confirme antes de agir.
