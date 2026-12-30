# Encerramento

Encerrar é uma decisão **humana**. A IA prepara e recomenda; não encerra sozinha.

## Critérios

- `06-validacao.md` com resultado e status (validado, parcialmente validado, não validado ou descartado).
- `FINAL_STATUS` no `09`: `RESOLVED`, `PARTIAL_WITH_FOLLOWUPS`, `COMPLETED_WITH_DEFERRED_ITEMS`,
  `SUPERSEDED` ou `NO_ACTION_REQUIRED`. Não trate encerramento administrativo como validação técnica aprovada.
- Follow-ups com dono, prazo e task Jira no `07`.
- `custo: sim`: relatórios 10 e 11 completos e comprovante em `anexos/aprovacao/`.
- `custo: reducao`: relatórios 10 e 11 completos, com a economia (antes e depois, período, fonte); sem aprovação de gasto.
- `monitoramento: nao`, ou decisão humana registrada no `08`.
- Nenhum segredo nos arquivos; `scripts/validate-repository-hygiene.ps1` limpo.

## Passos

1. **Proposta de promoção (a IA faz, sem ser chamada).** Ao preparar o encerramento, antes do passo 5, a IA:
   - procura na `base-conhecimento/` uma nota que já cubra o assunto (atualizar é melhor que duplicar);
   - preenche a seção "Deve virar entrada na `base-conhecimento`?" do `07` com a **recomendação** (Sim ou Não),
     o motivo e o destino sugerido, seguindo os critérios de `references/promocao-base.md`;
   - se a recomendação for Sim, apresenta ao usuário um **rascunho sanitizado** da nota (no chat, ou em
     `anexos/trabalho/`), sem criar arquivo na `base-conhecimento/`;
   - pede ao usuário a decisão: promover agora, promover depois (registrar o prazo no `08`) ou não promover.
   Isso tem de acontecer **antes** do passo 5, porque a limpeza move os anexos para a quarentena e o rascunho
   precisa das evidências.
2. Pessoa registra no `08`: `ENCERRAMENTO_APROVADO: SIM`, quem aprovou e quando.
3. Atualize o frontmatter do `01`: `situacao: encerrado` e `data_encerramento`.
4. `scripts/validate-acionamentos.ps1 -CasePath <pasta>` sem erros. O validador avisa se o `07` está sem a decisão
   de promoção ou se há promoção marcada sem `Promovido à base` no `08`.
5. `scripts/encerrar-acionamento.ps1 -Caso <pasta>` (simulação) e, com a confirmação humana, `-Confirmar`.
   Para reabrir depois: `scripts/reabrir-acionamento.ps1 -Caso <pasta> -Jira <CHAVE-123> -Motivo <texto>`
   (promove `modelo: 1` ao 2; use `-WhatIf` primeiro).
6. Se a decisão foi promover: PR `docs(base): promove <assunto>` conforme `references/promocao-base.md`; depois do
   merge, registre `Promovido à base: <caminho>` no `08`.
7. `scripts/sincronizar-acionamentos.ps1 -Aplicar` e PR.

Casos com `retencao: estendida` não passam pelo passo 5 sem decisão humana e motivo no `08`.
