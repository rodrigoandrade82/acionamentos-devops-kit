# Promoção à base de conhecimento (resumo)

A norma completa está em `docs/promocao-base-conhecimento.md`. Este resumo é só para a IA conduzir o fluxo; **a decisão
de promover e a revisão do PR são humanas**.

## Quando a IA propõe

A IA propõe **por conta própria** ao preparar o encerramento (veja `references/encerramento.md`, passo 1), sem esperar
o pedido do usuário. A proposta tem três partes: recomendação e destino no `07`, busca de nota existente e rascunho
sanitizado para o usuário revisar. A IA não cria arquivo na `base-conhecimento/` nem abre PR sem aprovação. Se a
resposta for "não promover", registre o motivo no `07`.

## Antes de propor

- O acionamento está `encerrado` (ou o aprendizado está consolidado no `07-retrospectiva.md`) e tem causa raiz confirmada.
- O conteúdo é reutilizável e não duplica uma nota existente (procure na `base-conhecimento/` antes).
- Casos com `retencao: estendida` só entram com revisão de segurança e sem indicadores do incidente (IPs, usuários, sessões).

## Ao redigir a nota

- Local: `11-IA/Casos-Reais/<tecnologia>/`, `09-Troubleshooting/`, `08-Runbooks/` ou `12-Projetos/`; nome em minúsculas com hífens
  (em Runbooks e Troubleshooting, com o prefixo numérico sequencial da pasta).
- Sanitize: IDs de conta viram `<account-id-N>`; sem segredos, tokens, e-mails nem IPs de pessoas; sem links para anexos descartados.
- Frontmatter obrigatório: `knowledge_type`, `status`, `owner`, `source`, `historical` (valores válidos no doc).
- Recomendado: linha `Origem: acionamentos/<id-do-caso>` e seção "Casos relacionados" no corpo.
- Rode `scripts/sanitizar-evidencias.ps1` (simulação) e `scripts/validate-repository-hygiene.ps1 -ValidateLinks`.

## PR

Branch `docs/promove-<assunto>` a partir de `main`; título `docs(base): promove <assunto>`; checklist do doc na descrição.
Push e PR só com autorização humana explícita. Depois do merge, registre no `08` do caso: `Promovido à base: <caminho>`.

O PR de promoção é **por assunto** e fica fora do PR semanal de acionamentos (motivos em
`docs/promocao-base-conhecimento.md`, seção 5.1). A linha `Promovido à base` no `08` vai como commit na branch
semanal. Na sexta-feira, revise as promoções pendentes antes de marcar o PR semanal como pronto.
