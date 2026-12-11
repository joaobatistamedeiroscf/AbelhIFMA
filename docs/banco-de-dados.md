# Banco de dados do AbelhIFMA (Cloud Firestore)

Tudo fica dentro do documento do usuário, `usuarios/{uid}`, onde `uid` é o id do
Firebase Authentication. Só o dono lê e grava (veja `firestore.rules`).

```
usuarios/{uid}
├── criatorios/{id}
├── colonias/{id}       (criatorioId)
├── atividades/{id}     (coloniaId; tipo revisao | manejo)
├── tarefas/{id}        (criatorioId e coloniaId opcionais)
└── producoes/{id}      (criatorioId; coloniaId opcional)
```

Convenções:

- Enums são gravados pelo `.name` (`apiario`, `atencao`, `media`...).
- Datas são `timestamp` (o app grava `DateTime`; o serviço converte de volta).
- O id é o próprio id do documento (não é gravado como campo).
- Leitura tolerante: cada modelo tem `fromFirestore(id, dados)` usando a classe `Ler`,
  que nunca lança (campo ausente ou com tipo errado vira o valor padrão).
- Edição: `Salvar(mesclar: true)` grava os campos enviados por inteiro e mantém os
  outros. Exclusão: `Excluir`. Vários documentos: um único lote.

## `usuarios/{uid}` — perfil

| Campo | Tipo | Observação |
| --- | --- | --- |
| `nome` | string | também no `displayName` do Auth |
| `email` | string | |
| `papel` | string | padrão "Gestor rural" |
| `criadoEm` | timestamp | gravado no cadastro |
| `preferencias` | map | veja abaixo |

### `preferencias`

| Campo | Tipo | Valores | Padrão |
| --- | --- | --- | --- |
| `horaLembrete` | int | 0–23 | 8 |
| `minutoLembrete` | int | 0–59 | 0 |
| `unidadeProducao` | string | `kg`, `g`, `L`, `ml` | `kg` |
| `tipoCriacao` | string | `apicultura`, `meliponicultura`, `ambos` | `ambos` |

## `criatorios/{id}`

| Campo | Tipo | Obrigatório |
| --- | --- | --- |
| `nome` | string | sim |
| `tipo` | `apiario` \| `meliponario` | sim |
| `localizacao` | string | sim |
| `municipio` | string | sim |
| `estado` | string (UF) | sim |
| `descricao` | string | não |
| `observacoes` | string | não |

## `colonias/{id}`

| Campo | Tipo | Observação |
| --- | --- | --- |
| `criatorioId` | string | criatório dono |
| `identificacao` | string | "A-001", "M-003" |
| `especie`, `tipoCaixa`, `origem` | string | caixas listadas em `TipoCriatorio.tiposCaixa`; nomes antigos ("INPA", "Fernando Oliveira", "Nordestina", "Top bar") são convertidos na leitura por `NomesDeCaixa.normalizar` |
| `dataInstalacao` | timestamp | |
| `status` | `ativa` \| `atencao` \| `problema` \| `inativa` | recalculado pela revisão mais recente |
| `forca` | string | "Forte", "Média", "Fraca" |
| `presencaRainha` | string | "Confirmada", "Não observada", "Não" |
| `detalhes` | map<string, string> | quadros/discos, alimento, e os campos da última revisão ("Situação da cria", "Disponibilidade de alimento", "Estado da colmeia", "Condição da entrada", "Responsável (última revisão)") |
| `ultimaRevisao` | timestamp \| null | data da revisão mais recente |

## `atividades/{id}` — histórico

| Campo | Tipo | Observação |
| --- | --- | --- |
| `coloniaId` | string | |
| `tipo` | `revisao` \| `manejo` | |
| `titulo` | string | "Revisão" ou o tipo de manejo |
| `descricao` | string | resumo exibido ("Força forte • Rainha presente") |
| `data` | timestamp | |
| `responsavel` | string | novo; opcional nos registros antigos |
| `observacoes` | string | novo; opcional |
| `dados` | map<string, string> | novo; campos da revisão ou `descricao` do manejo |

Chaves de `dados` numa revisão (`CampoRevisao`): `forca`, `rainha` ("Sim"/"Não"),
`cria`, `alimento`, `estadoColmeia` (apiário), `condicaoNinho` e `condicaoEntrada`
(meliponário), `numero1` e `numero2` (quadros de cria/quantidade de quadros no
apiário; discos de cria/potes de alimento no meliponário).

## `tarefas/{id}`

| Campo | Tipo | Observação |
| --- | --- | --- |
| `titulo` | string | obrigatório |
| `descricao` | string | |
| `criatorioId`, `coloniaId` | string \| null | vínculos opcionais |
| `data` | timestamp | dia da tarefa (o lembrete usa o horário das preferências) |
| `prioridade` | `baixa` \| `media` \| `alta` | |
| `concluida` | bool | concluir cancela o lembrete |
| `lembrete` | bool | |

## `producoes/{id}`

| Campo | Tipo | Observação |
| --- | --- | --- |
| `criatorioId` | string | |
| `coloniaId` | string \| null | aparece nos detalhes da colônia |
| `produto` | string | Mel, Própolis, Pólen, Cera, Geleia real |
| `quantidade` | number | ≥ 0 |
| `unidade` | `kg` \| `g` \| `L` \| `ml` | totais: kg+g e L+ml, nunca misturados |
| `data` | timestamp | |
| `observacoes` | string | |

## Exclusões em cascata

| Ação | Documentos apagados (um lote) |
| --- | --- |
| Excluir criatório | o criatório, suas colônias, as atividades dessas colônias, as produções e as tarefas ligadas ao criatório ou às colônias |
| Excluir colônia | a colônia e as atividades dela |
| Excluir conta | todos os documentos das 5 subcoleções e `usuarios/{uid}`; depois a conta do Auth |

## Dados de exemplo

Gravados com ids `exemplo-...` (inclusive nos vínculos), para "Remover dados de
exemplo" apagar só eles. Os campos seguem as mesmas regras acima.
