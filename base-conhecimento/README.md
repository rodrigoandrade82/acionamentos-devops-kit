---
knowledge_type: index
status: current
owner: devops
source: internal
historical: false
---

# Base de conhecimento

Conhecimento reutilizável e sanitizado, promovido dos acionamentos conforme
[`docs/promocao-base-conhecimento.md`](../docs/promocao-base-conhecimento.md).

Ela é consultada **antes** de cada correção (regra no [`AGENTS.md`](../AGENTS.md)). Para a busca funcionar, precisa ser
pequena e fácil de achar.

## Onde guardar

| Você quer registrar | Pasta |
|---|---|
| Um erro: sintoma, diagnóstico e solução | `09-Troubleshooting/` |
| Um passo a passo que a equipe repete | `08-Runbooks/` |
| O que aconteceu em um caso específico, com valor para outros | `11-IA/Casos-Reais/<tecnologia>/` |
| Uma decisão de arquitetura ou de projeto | `12-Projetos/` |

As pastas são criadas quando a primeira nota chega.

## Regras para não virar um amontoado

1. **Uma nota por problema.** Aconteceu de novo? Atualize a nota e acrescente o caso em "Casos relacionados".
2. **Nome pelo problema,** não pela data ou pelo chamado: `erro-502-keep-alive`, não `ajuste-de-terca`.
3. **Escreva o erro como ele aparece** na tela ou no log: é por ele que a busca encontra a nota.
4. **Mesma estrutura:** sintoma, causa, diagnóstico, solução, validação e origem. Copie o
   [modelo de nota](../templates/nota-base.md).
5. **Marque o que venceu:** `status: historical` ou `needs_review`, em vez de deixar como atual.
6. **Só o que serve de novo.** Detalhe de um dia específico fica no acionamento.
7. **Acrescente a nota no índice abaixo.**

## Índice

| Problema | Serviços | Nota |
|---|---|---|
| Erro 502 intermitente | load balancer, Node.js | [keep-alive](09-Troubleshooting/01-erro-502-keep-alive.md) |

## Usar com o Obsidian

As notas são arquivos Markdown. No Obsidian, escolha **Abrir pasta como cofre** e selecione `base-conhecimento/`.
O uso é opcional: a base funciona no editor que a equipe já usa.

## Como buscar

```powershell
git grep -il "502" -- base-conhecimento acionamentos
```
