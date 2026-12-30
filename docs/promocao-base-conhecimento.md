# Promoção de um acionamento à base de conhecimento

A `base-conhecimento/` guarda conhecimento **permanente, reutilizável e sanitizado**. Um acionamento não entra nela
automaticamente: a promoção é uma decisão registrada, feita por PR, com revisão. O CI valida o que for possível
(`scripts/validate-repository-hygiene.ps1`); o restante é conferido no checklist deste documento.

## 1. Quando promover

Promova quando **todos** os itens abaixo forem verdadeiros:

1. O acionamento está `encerrado` (`situacao: encerrado`) ou o aprendizado já está consolidado em um `07-retrospectiva.md`.
2. Há **causa raiz confirmada** ou um aprendizado explícito e verificável (não hipótese).
3. O conteúdo é **reutilizável**: descreve um padrão, um erro recorrente, um procedimento ou uma decisão que serve a outros
   casos, e não só ao contexto daquele dia.
4. A decisão de promover está registrada no `07-retrospectiva.md` (pergunta "Deve virar entrada na `base-conhecimento`?").
5. Quem promove consegue sanitizar o texto sem perder o sentido (seção 3).

## 2. Quando não promover

- Hipótese não confirmada, investigação em andamento ou caso `aberto`.
- Conteúdo específico de um único momento (valores, horários, filas de um incidente) que não generaliza.
- Casos com `retencao: estendida` (incidentes de segurança, exclusão de contas, recuperação de dados): só com revisão
  explícita de segurança, removendo indicadores do incidente (IPs de origem, nomes de usuários, identificadores de sessão).
- O que já existe na base: **atualize a nota existente** em vez de criar outra.

## 3. Sanitização obrigatória

| Item | Regra na base |
|---|---|
| IDs de conta AWS (12 dígitos) | Sempre mascarados: `<account-id-dev>`, `<account-id-sandbox>`, `<account-id-legado>` ou `<account-id>`. **O CI reprova** 12 dígitos na base |
| Segredos, tokens, chaves, cookies, connection strings | Nunca. Podem aparecer **nomes** de secrets, não valores |
| IDs de chave AWS (`AKIA`/`ASIA`) | Mascarados como `AKIA…<4 últimos>` ou removidos |
| Dados pessoais (clientes, e-mails, IPs de pessoas) | Nunca |
| Caminhos locais com usuário (`C:\Users\<nome>`) | `C:\Users\<usuario>` |
| Links para anexos descartados ou para outros repositórios | Viram texto; só link para o que existe no repositório |

Antes do PR rode `scripts/sanitizar-evidencias.ps1 -Path <arquivo-ou-pasta>` (simulação) e revise o resultado. Ele não
substitui a leitura humana.

## 4. Onde e como criar a nota

- **Onde:** `11-IA/Casos-Reais/<tecnologia>/` para casos reais; `09-Troubleshooting/` para sintoma, diagnóstico e solução;
  `08-Runbooks/` para procedimentos operacionais; `12-Projetos/` para decisões de projeto.
- **Nome do arquivo:** minúsculas, palavras separadas por hífen e sem datas nem IDs (`eks-pod-identity-sqs-access-denied.md`).
  Em `08-Runbooks/` e `09-Troubleshooting/` o nome leva o prefixo numérico sequencial da pasta (`01-...`, `02-...`).
- **Origem (recomendado):** na nota, uma linha `Origem: acionamentos/<id-do-caso>` e a seção "Casos relacionados",
  para rastrear o aprendizado até o acionamento.
- **Frontmatter obrigatório** (o CI reprova se faltar ou se um valor estiver fora da lista):

```yaml
---
knowledge_type: case_history      # case_history | reference | troubleshooting | runbook | script | project | template | dashboard | index
status: historical                # current | historical | approved | needs_review
owner: devops
source: internal
historical: true                  # true para casos já encerrados; false para conteúdo vivo
services: [kubernetes, eks]       # recomendado
environments: [dev]               # recomendado
risk_level: low                   # recomendado: low | medium | high | critical
review_status: pending            # recomendado: pending | reviewed
---
```

Use `owner: NEEDS_HUMAN_VALIDATION` ou `status: needs_review` quando o conteúdo ainda depende de validação humana; o CI
emite um **aviso** (não bloqueia), para a pendência ficar visível.

## 5. Fluxo

1. Marque "Sim" no `07-retrospectiva.md` e preencha o destino sugerido.
2. Crie a branch `docs/promove-<assunto>` a partir de `main`.
3. Crie ou atualize a nota, sanitize e confira o checklist abaixo.
4. Rode `scripts/validate-repository-hygiene.ps1 -ValidateLinks` e `scripts/validate-acionamentos.ps1`.
5. Abra o PR com título `docs(base): promove <assunto>`, descrevendo o caso de origem e o que foi removido na sanitização.
6. Depois do merge, registre no `08-retomada.md` do caso: `Promovido à base: base-conhecimento/<caminho>`.

A promoção nunca é automática: IA pode propor e redigir, mas a decisão e a revisão do PR são humanas.

### 5.1 PR por assunto, fora do lote semanal

Cada promoção tem **PR próprio** (`docs/promove-<assunto>`, a partir de `main`), e não entra no PR semanal de
acionamentos. Motivos: a nota da base é conteúdo permanente, com revisão e sanitização próprias; o lote semanal
carrega evidências que só são revisadas na sexta-feira, e uma promoção não deve esperar por ele nem ficar presa a
ele; e um PR por assunto é revertido e rastreado sem afetar os demais casos.

Dois registros ficam na branch semanal, não no PR de promoção:

- a decisão no `07` (`- [x] Sim` / `- [x] Não`), feita ao encerrar o caso;
- a linha `Promovido à base: <caminho>` no `08`, depois do merge do PR de promoção.

Na revisão de sexta-feira, confira as promoções pendentes: o validador avisa `07` sem decisão ou Sim sem
`Promovido à base`, e o relatório mensal lista os encerrados nessa situação (todos os meses). Decida cada um
antes de marcar o PR semanal como pronto: promover agora, adiar com prazo no `08`, ou registrar Não com o motivo.

## 6. Checklist do PR

Copie para a descrição do PR:

```markdown
- [ ] Acionamento encerrado e causa raiz confirmada (ou aprendizado explícito)
- [ ] Conteúdo reutilizável, sem duplicar nota existente
- [ ] Decisão registrada no 07-retrospectiva.md
- [ ] IDs de conta mascarados (`<account-id-N>`); nenhum 12 dígitos
- [ ] Sem segredos, tokens, e-mails, IPs de pessoas nem dados pessoais
- [ ] Sem links para anexos descartados; origem do acionamento indicada (recomendado)
- [ ] Frontmatter completo e valores válidos
- [ ] Higiene e validador passando; revisão de outra pessoa
```

## 7. Manutenção

- Nota `current` que ficou desatualizada vira `historical` (com `historical: true`) ou é corrigida por PR.
- Ao revisar uma nota, registre `reviewed_at: AAAA-MM-DD` (já usado em várias notas) e troque `review_status: pending`
  por `reviewed`, ou remova o campo.
- Conhecimento vivo (runbooks e troubleshooting) deve ser revisado quando o ambiente mudar; marque `needs_review` se houver dúvida.
