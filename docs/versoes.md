# Versão de estudo e versão comercial

O kit deste repositório é completo e pode ser usado sem custo para estudo e outros fins não comerciais. A versão comercial
acrescenta o direito de uso na empresa, integrações e acompanhamento.

## Comparação

| | Estudo (gratuita) | Comercial (paga) |
|---|---|---|
| Uso permitido | Não comercial, conforme a [licença](../LICENSE) | Na empresa, conforme o contrato |
| Modelo de 11 arquivos, scripts e validações | Sim | Sim |
| Relatórios, base de conhecimento e regras para IA | Sim | Sim |
| Identidade visual, papéis e limites de custo | Você adapta | Adaptados à sua empresa |
| Gestor de tasks | Jira | Jira ou Azure DevOps |
| Implantação e treinamento | Pelo [manual](manual.md) | Com acompanhamento |
| Suporte | Issues, sem prazo garantido | Conforme o contrato |
| Preencher o caso com o título e a descrição da task | Não | Sim, com revisão antes de gravar |
| Comentar o caso na task | Não | Sim, com confirmação |
| Casos parecidos | Pesquisa manual | Lista ao abrir o caso, por palavras |
| Mascaramento de CPF e telefone brasileiro | Não | Sim, em formatos reconhecidos |
| Aviso de ocorrência repetida (PagerDuty ou Jira Service Management) | Não | Opcional, sob encomenda |
| Integração com Slack ou Teams | Não | Sob encomenda |
| Painel de indicadores | Não | Sob encomenda |

**Sob encomenda** quer dizer que o recurso ainda não está pronto: escopo, prazo e valor são definidos na proposta.

## Aviso de ocorrência repetida

Quando um problema volta, o risco é aplicar a correção antiga sem conferir se a causa é a mesma. Este recurso leva o
histórico até o analista antes da correção.

1. A ferramenta de alerta abre um incidente.
2. A integração compara serviço, ambiente e tipo de erro com os casos e as notas da base de conhecimento.
3. Se encontrar um caso parecido, acrescenta uma nota ao incidente com o link do caso e da solução anterior.
4. O analista revalida: a causa é a mesma? A solução ainda vale? O que mudou no ambiente?
5. O novo caso é registrado com referência ao anterior.
6. No encerramento, o analista confirma, corrige ou substitui a nota da base, com revisão por PR.

Limites previstos:

- a integração sugere e nunca corrige o ambiente nem altera a base sozinha;
- a nota leva só o identificador e os links, sem logs nem dados do ambiente;
- a repetição não gera um novo chamado: a informação entra no incidente já aberto;
- a empresa precisa ter a própria conta na ferramenta escolhida.

### Ferramenta de alerta

O uso de uma ferramenta de alerta é opcional. A assinatura é da empresa, na conta dela, e a integração é orçada à parte.

- **PagerDuty:** tem plano gratuito para até 5 usuários, com limites de recursos; acima disso, é necessário um plano pago.
- **Jira Service Management:** tem plano gratuito para até 3 atendentes, e a integração pode exigir um plano superior.

Preços e limites são definidos pelos fornecedores e podem mudar. Confira em
[preços do PagerDuty](https://www.pagerduty.com/pricing/) e
[preços da Atlassian](https://www.atlassian.com/collections/service/pricing).

Na versão de estudo, o mesmo cuidado é manual: pesquise em `base-conhecimento/` e `acionamentos/` antes de corrigir e
informe a task anterior em `-JiraRelacionados` ao criar o caso.

## Contato

Para usar na empresa ou pedir uma integração, escreva para
[rodrigo.andrade@rfsacloudops.com.br](mailto:rodrigo.andrade@rfsacloudops.com.br).
