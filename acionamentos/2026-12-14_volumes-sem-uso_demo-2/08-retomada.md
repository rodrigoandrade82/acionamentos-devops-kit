# Retomada

Checkpoint contínuo. Atualize a cada etapa relevante, mudança de hipótese, bloqueio, decisão
humana ou encerramento. Quem retomar o acionamento começa por aqui.

## Identificação

- Acionamento: 2026-12-14_volumes-sem-uso_demo-2
- Task Jira: DEMO-2
- Data de abertura: 2026-12-14
- Tópico: volumes-sem-uso

## Estado

- Situação: aberto
- STATUS_INTERNO: HUMAN_ACTION_REQUIRED
- HUMAN_ACTION_REQUIRED: confirmar a remoção dos seis volumes (Pessoa Exemplo C)
- ENCERRAMENTO_APROVADO: NAO

## Objetivo atual

Obter a confirmação para remover os seis volumes.

## Estado atual

Inventário pronto; nada foi removido.

## Última ação concluída

Lista enviada para confirmação em 2026-12-15.

## Validações executadas

Inventário conferido em modo somente leitura.

## Alterações realizadas

Nenhuma.

## Alterações live

ALTERAÇÕES_LIVE: NENHUMA

## Registro de IA

Cada IA que atuar no acionamento acrescenta uma linha. Outra IA além de Codex e Claude também
se identifica aqui.

| Data | Ferramenta | Modelo | Escopo da sessão | Arquivos tocados |
|---|---|---|---|---|
| 2026-12-14 | claude | não informado | bootstrap do acionamento | 01 a 11 |
| 2026-12-15 | claude | não informado | inventário e proposta | 03 a 05, 10 e 11 |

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

- Um volume ainda ser necessário.

## Pendências

- Confirmação da lista.

## Bloqueios

- A remoção depende da confirmação.

## Decisões humanas pendentes

- Autorizar a remoção dos seis volumes (Pessoa Exemplo C).

## Próximo passo exato

Receber a confirmação e criar os snapshots.

## Ponto exato de retomada

Passo 1 do plano em `05-correcao-sugerida.md`.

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
