# Política de evidências e artefatos

## Objetivo

Define o que pode ser versionado em um acionamento e evita que evidências sejam confundidas com
cópias de repositórios, dependências, builds ou credenciais. Vale para arquivos novos e é conferida
por `scripts/validate-repository-hygiene.ps1` (hook `pre-push` e CI).

## Allowlist por pasta

| Local | Permitido |
|---|---|
| raiz do acionamento | `.md`, `.html` |
| `relatorios/` (um nível, sem subpastas) | `.html` |
| `anexos/evidencias/` (até 3 níveis de subpasta) | `.md`, `.png`, `.jpg`, `.jpeg`, `.pdf` |
| `anexos/aprovacao/` | `.png`, `.jpg`, `.jpeg`, `.pdf` |
| `anexos/trabalho/` | qualquer coisa, mas **não versionada** (o Git ignora) |

Todo o resto sai do repositório. Logs, JSON, CSV, scripts e dumps usados na análise ficam em
`anexos/trabalho/` enquanto o caso está aberto e são removidos ao encerrar (veja abaixo). O que
importa deles é **resumido em `03-evidencias.md`**.

## Regras para `.md` em `evidencias/`

- Passam pelos mesmos detectores de segredo dos demais documentos.
- `.html` não é aceito em `evidencias/` (pode embutir script e dependência externa). Um HTML de apoio
  entra em `relatorios/` (ou na raiz, se for um dos arquivos canônicos ou um extra numerado de `12` em diante).
- Arquivos com nome canônico de acionamento (`01-problema.md` a `11-*`) são rejeitados.
- Mais de 100 arquivos `.md` em um caso geram aviso de revisão.

## Proibido

- `.env`, credenciais, tokens, kubeconfigs com credenciais e private keys.
- Terraform state, `.terraform` e binários de provider.
- `node_modules`, `bin`, `obj`, `dist`, `build`, `coverage` e caches.
- Clones, worktrees e checkouts de outros repositórios, e diretórios `.git`. Pastas cujo nome
  **contenha** `worktree`, `clone`, `checkout` ou `node_modules` nunca entram, em nenhum nível.
- Credential reports, exports de secret scanning e dumps integrais sensíveis.

## Imagens, PDFs e aprovações

- Nenhuma imagem ou PDF entra sem revisão humana: nenhum scanner cobre bem esses formatos.
- Comprovantes de aprovação: `aprovacao-ceo`, `aprovacao-techleader`, `aprovacao-gerente-ti`
  (sufixo `-2`, `-3` se houver mais de um), em `.png`, `.jpg`, `.jpeg` ou `.pdf`.
  E-mail entra **exportado em PDF ou como print**; `.eml` e `.msg` não entram (trazem cabeçalhos
  completos). Registre só aprovador, data e escopo; sem endereços desnecessários.

## O que registrar e o que mascarar

- Podem ser registrados: nomes de secrets, URL do Jira, ARNs, IDs, roles, policies, branches, PRs e runs,
  desde que não revelem valor sensível.
- Nunca: passwords, access keys, valores de secret, PATs, tokens, cookies, private keys, registration tokens.
- ID de chave de acesso AWS (`AKIA`/`ASIA`) é sempre mascarado como `AKIA…<4 últimos>`.
- `scripts/sanitizar-evidencias.ps1` (simulação por padrão) mascara os padrões comuns. Não substitui revisão.

## Tamanho

Até 1 MiB normal; de 1 a 10 MiB gera aviso e exige justificativa no `03-evidencias.md`; acima de
10 MiB é bloqueado.

## Limpeza no encerramento e quarentena

Ao encerrar, `scripts/encerrar-acionamento.ps1` lista o que está fora da allowlist (simulação).
Com `-Confirmar`, **move** esses arquivos para `quarentena-acionamentos\<acionamento>\`
(ao lado da pasta do repositório ou em `DEVOPS_QUARENTENA`; use um local não sincronizado), com manifesto (caminho, tamanho, SHA-256).
A exclusão definitiva só ocorre depois de 30 dias, com `scripts/limpar-quarentena.ps1 -Confirmar`
e confirmação humana. Casos com `retencao: estendida` (por exemplo, evidência ligada a exclusão de
contas ou recursos em produção) exigem decisão humana e motivo no `08-retomada.md`.
Não abra Codex nem Claude dentro da quarentena.
