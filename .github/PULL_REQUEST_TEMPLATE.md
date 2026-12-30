## Resumo

<!-- O que muda e por quê, em poucas linhas. -->

## Tipo de mudança

- [ ] Acionamento novo ou atualizado (`acionamentos/`)
- [ ] Promoção à `base-conhecimento` (ver `docs/promocao-base-conhecimento.md`)
- [ ] Scripts, templates, CI ou documentação do processo

## Checklist

- [ ] `scripts/validate-acionamentos.ps1` e `scripts/validate-repository-hygiene.ps1 -ValidateLinks` passam
- [ ] Sem segredos, tokens, e-mails nem dados pessoais; imagens e PDFs só com revisão humana
- [ ] Staging por caminho (sem `git add .`) e commits no formato `type(scope): mensagem`

### Se for promoção à base

- [ ] Acionamento encerrado e causa raiz confirmada (ou aprendizado explícito)
- [ ] Conteúdo reutilizável, sem duplicar nota existente; decisão registrada no `07-retrospectiva.md`
- [ ] IDs de conta mascarados (`<account-id-N>`); frontmatter completo; origem `acionamentos/<id>` indicada (recomendado)
