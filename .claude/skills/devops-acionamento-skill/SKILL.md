---
name: devops-acionamento-skill
description: Conduz um acionamento DevOps/SRE no modelo 01-11 deste repositório (Jira, evidências, análise, custo, aprovação, validação, retomada e encerramento). Use ao criar, analisar, retomar ou encerrar um acionamento.
---

# Skill: devops-acionamento

As regras normativas estão no `AGENTS.md`. Esta skill só descreve o **fluxo**; não as repete.

## Antes de começar

1. Leia o `AGENTS.md` e, se o acionamento já existir, o `08-retomada.md` (confirme o estado real).
2. Identifique-se: acrescente a sua ferramenta em `ia:` (frontmatter do `01`) e uma linha no
   Registro de IA do `08`.

## Fluxo

1. **Criar**: `scripts/criar-acionamento.ps1 -Topico <topico> -Jira <CHAVE-123> [-Categoria ...] [-Ambiente ...]`.
2. **Jira → 01 e 02**: leia a issue com o conector do Jira, resuma e **sanitize** antes de gravar.
   Veja o que existe em `anexos/evidencias/` antes de analisar.
3. **Evidenciar (03)**: comandos, saídas e links sanitizados; o bruto fica em `anexos/trabalho/`.
4. **Analisar (04)**: **antes de sugerir correção**, busque na `base-conhecimento/` e nos casos antigos e preencha
   **Casos parecidos** (`AGENTS.md`, "Consulta antes de corrigir"). Depois: hipóteses, achados e causa raiz.
5. **Corrigir (05)**: proposta, riscos, rollback e a seção **Impacto de custo**. Se houver custo,
   preencha o 10 e o 11 e **pare**: a aprovação humana vem antes de qualquer criação de recurso.
   Se o acionamento só **diminui** um custo recorrente (sem criar nem ampliar recurso), use `custo: reducao`
   e registre a economia no 10 e no 11; não há aprovação de gasto.
6. **Validar (06)**: testes, runtime, critérios de aceite.
7. **Atualizar 08 e 09** a cada etapa relevante (estado, última ação, próximo passo, bloqueios). Revise junto o
   `HUMAN_ACTION_REQUIRED` (regra no `AGENTS.md`): `NONE` só se nada depende de uma pessoa. O 09 é obrigatório com ou sem
   atuação: registre o que foi recebido (Jira ou problema), o que foi analisado e o que foi feito (Infra/DevOps ou DEV); ao abrir,
   preencha título, resumo e problema; ao encerrar, complete início × final e a conclusão.
8. **Retrospectiva (07)**: aprendizados e a decisão sobre promover à `base-conhecimento`
   (critérios e checklist em `references/promocao-base.md`; a decisão e o PR são humanos).
   **Proativo:** ao fechar a retrospectiva, ou sempre que o usuário falar em encerrar, a IA propõe a promoção
   sem esperar ser chamada: recomendação no `07`, busca de nota existente e rascunho sanitizado. Não cria
   arquivo na `base-conhecimento/` sem a aprovação do usuário. Proponha antes de limpar os anexos.
9. **Validar o caso**: `scripts/validate-acionamentos.ps1 -CasePath <pasta>`.
10. **Encerrar** só com decisão humana: veja `references/encerramento.md`.
11. **Reabrir** um caso encerrado ou do modelo reduzido (`modelo: 1`): `scripts/reabrir-acionamento.ps1 -Caso <pasta>
    -Jira <CHAVE-123> -Motivo <texto> -Ia <ferramenta> -WhatIf`; confira o plano e rode sem `-WhatIf` com
    autorização humana.

## Limites

- Sem alterações live, deploy ou criação de recurso sem autorização humana explícita.
- Sem segredos, tokens, cookies ou URLs autenticadas em nenhum arquivo.
- Não use `git add .` nem `git add -A`. Não faça push em `main`.
- Escrever no Jira só com aprovação registrada no `08`.

## Referências

- `references/modelo-01-11.md`: o que vai em cada arquivo.
- `references/encerramento.md`: critérios e passos de encerramento.
- `references/padroes-branch.md`: branch, commit e PR.
