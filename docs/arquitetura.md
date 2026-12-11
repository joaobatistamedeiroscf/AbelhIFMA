# Arquitetura do AbelhIFMA

Telas, navegação e componentes implementados a partir do
[protótipo no Figma](https://www.figma.com/design/ZNXmaVmDEoKhlbyt0HbF9p/Projeto---AbelhIFMA).

## Estrutura de pastas

```
lib/
├── main.dart
├── app/
│   ├── app.dart                 # MaterialApp, tema, AppScope e rotas
│   └── routes/
│       ├── app_routes.dart      # nomes de todas as rotas
│       ├── app_router.dart      # rota → tela (onGenerateRoute)
│       └── app_navigation.dart  # context.abrirNaAba / abrirTelaCheia / reiniciarEm
├── core/                        # sem dependência de telas
│   ├── constants/               # assets e listas de opções dos formulários
│   ├── theme/                   # cores, espaçamentos, raios, tipografia, tons, ThemeData
│   └── utils/                   # breakpoints, formatação pt-BR, validadores
├── data/
│   ├── models/                  # Criatorio, Colonia, Atividade, Tarefa, Producao...
│   ├── mock/mock_data.dart      # dados de exemplo do Figma
│   ├── services/                # autenticação, banco e lembretes
│   │   ├── firebase/            #   Firebase Auth e Cloud Firestore
│   │   ├── dispositivo/         #   notificações locais (flutter_local_notifications)
│   │   └── memoria/             #   versões em memória (testes e demonstração)
│   ├── app_store.dart           # estado do app (ChangeNotifier)
│   └── app_scope.dart           # AppScope.of(context) / AppScope.read(context)
├── shared/
│   ├── extensions/              # modelo → cor/ícone do Design System
│   ├── mixins/                  # comportamentos repetidos das telas (veja abaixo)
│   └── widgets/                 # biblioteca reutilizável (importe widgets.dart)
│       ├── buttons/  cards/  chips/  feedback/
│       ├── inputs/   layout/ lists/  navigation/
│       └── widgets.dart
└── features/                    # uma pasta por área do app
    ├── splash/  auth/  home/  dashboard/  notificacoes/
    ├── criatorios/  colonias/  revisoes/  manejo/  historico/
    └── tarefas/  producao/  perfil/  legal/
```

## Navegação

```
Splash → Login ─┬─ Cadastro ──────────┐
                ├─ Recuperar senha    │
                └─────────────────────┴→ Home (HomeShell)
                                           ├─ Início → Notificações (sino) → Colônia / Tarefa
                                           ├─ Criatórios → Detalhes → Colônias → Colônia → Histórico
                                           ├─ Tarefas (agenda mensal filtra por data)
                                           ├─ Produção
                                           └─ Perfil → Editar perfil, Alterar senha, Preferências,
                                                       Termos, Privacidade, Excluir conta, Sair
```

- **HomeShell** dá a cada aba o próprio `Navigator`. Telas de consulta (detalhes,
  colônias, histórico) abrem **dentro da aba** com `context.abrirNaAba(...)` e mantêm a
  barra inferior, como no Figma. Cada aba lembra onde parou.
- **Formulários** (novo criatório, nova colônia, revisão, manejo, tarefa, produção)
  abrem **em tela cheia** com `context.abrirTelaCheia(...)`, sem a barra inferior.
- Tocar na aba atual volta para a tela inicial dela. O botão voltar do Android volta
  dentro da aba e depois para o Início.
- **Edição reaproveita o cadastro**: cada formulário recebe o id do registro existente
  como parâmetro opcional. Sem id, cadastra; com id, abre preenchido, salva as
  alterações e mostra o botão de excluir.

| Rota de edição | Tela reaproveitada | Argumento |
| --- | --- | --- |
| `editarCriatorio` | `NovoCriatorioScreen(criatorioId:)` | id do criatório |
| `editarColonia` | `NovaColoniaScreen(coloniaId:)` | id da colônia |
| `editarRevisao` | `NovaRevisaoScreen(atividadeId:)` | id da atividade |
| `editarManejo` | `RegistrarManejoScreen(atividadeId:)` | id da atividade |
| `editarTarefa` | `NovaTarefaScreen(tarefaId:)` | id da tarefa |
| `editarProducao` | `NovaProducaoScreen(args: NovaProducaoArgs(producaoId:))` | id da produção |

Onde editar e excluir:

- **Criatório**: menu ⋮ dos detalhes → Editar / Excluir (cascata num único lote:
  colônias, histórico delas, produções e tarefas ligadas).
- **Colônia**: menu ⋮ dos detalhes → Editar colônia / Excluir colônia.
- **Revisão e manejo**: toque no item do Histórico → edição com "Excluir".
- **Tarefa**: toque no card (a caixa de seleção continua concluindo) → edição com "Excluir".
- **Produção**: toque no card da tela Produção ou na lista dos detalhes da colônia.

Toda exclusão pede confirmação (`AppFeedback.confirmar(perigo: true)`) e mostra
`AppFeedback.sucesso` depois. A remoção acontece 400 ms após fechar a tela, para
não exibir "não encontrado" durante a animação.

## Responsividade

| Largura          | Comportamento                                                    |
| ---------------- | ---------------------------------------------------------------- |
| < 330 px         | Indicadores do Início em grade 2×2; campos lado a lado empilham. |
| até 840 px       | Barra de navegação inferior.                                     |
| ≥ 600 px         | Listas de cards viram grades de 2 colunas (`GradeResponsiva`).   |
| ≥ 840 px         | Barra inferior vira menu lateral (`AppSideNav`).                 |
| qualquer         | Conteúdo centralizado com largura máxima (`ResponsiveCenter`).   |

## Telas × frames do Figma

| Frame | Tela |
| --- | --- |
| 01 Splash | `features/splash/splash_screen.dart` |
| 02 Login (4 estados) | `features/auth/screens/login_screen.dart` |
| 03 Cadastro | `features/auth/screens/cadastro_screen.dart` |
| 04 Recuperação (2 estados) | `features/auth/screens/recuperar_senha_screen.dart` |
| 05 Dashboard | `features/dashboard/screens/dashboard_screen.dart` |
| 06 Lista de criatórios (2 estados) | `features/criatorios/screens/criatorios_screen.dart` |
| 07 Escolher tipo | `features/criatorios/screens/escolher_tipo_screen.dart` |
| 08 / 09 Novo apiário / meliponário | `features/criatorios/screens/novo_criatorio_screen.dart` |
| 10 Detalhes do criatório | `features/criatorios/screens/criatorio_detalhes_screen.dart` |
| 11 Lista de colônias (2 estados) | `features/colonias/screens/colonias_screen.dart` |
| 12 Nova colônia (2 tipos) | `features/colonias/screens/nova_colonia_screen.dart` |
| 13 / 14 Detalhes da colônia | `features/colonias/screens/colonia_detalhes_screen.dart` |
| 15 Nova revisão (2 tipos) | `features/revisoes/screens/nova_revisao_screen.dart` |
| 16 Histórico | `features/historico/screens/historico_screen.dart` |
| 17 Registrar manejo (2 tipos) | `features/manejo/screens/registrar_manejo_screen.dart` |
| 18 Tarefas | `features/tarefas/screens/tarefas_screen.dart` |
| 19 Nova tarefa | `features/tarefas/screens/nova_tarefa_screen.dart` |
| 20 Produção | `features/producao/screens/producao_screen.dart` |
| 21 Nova produção | `features/producao/screens/nova_producao_screen.dart` |
| 22 Perfil | `features/perfil/screens/perfil_screen.dart` |
| Editar perfil | `features/perfil/screens/editar_perfil_screen.dart` |
| Alterar senha | `features/perfil/screens/alterar_senha_screen.dart` |
| Preferências | `features/perfil/screens/preferencias_screen.dart` |
| Excluir conta | `features/perfil/screens/excluir_conta_screen.dart` |
| Central de notificações | `features/notificacoes/screens/notificacoes_screen.dart` |
| Termos / Privacidade | `features/legal/screens/documento_legal_screen.dart` |

As variações Apiário/Meliponário usam **uma única tela**: textos, espécies, tipos de
caixa e tipos de manejo vêm do enum `TipoCriatorio`.

## Componentes reutilizáveis (frame "11 — Componentes")

| Grupo do Figma | Widget |
| --- | --- |
| Botões e ações | `AppButton` (principal, sucesso, secundário, perigo, carregando) |
| Inputs e selects | `CaixaDeTexto`, `CampoSenha`, `CampoFormulario`, `CampoSelecao`, `CampoData`, `CampoResponsavel`, `LinhaFormulario`, `IconeSvg` |
| Chips e filtros | `StatusChip`, `FiltroChips`, `ChipsSelecao`, `StatCard`, `LinhaIndicadores` |
| Card de criatório | `CriatorioCard`, `CriatorioResumoCard` |
| Card de colônia | `ColoniaCard` |
| Card de tarefa | `TarefaCard`, `ProgressoCard` |
| Navegação | `AppHeader.logo`, `AppHeader.voltar`, `HeaderIconButton`, `AppBottomNav`, `AppSideNav` |
| Feedback | `InfoBanner`, `AlertaErro`, `AppFeedback.sucesso`, `LoadingIndicator` |
| Agenda | `CalendarioMensal` (dias com tarefas marcados), `ChipRemovivel` (filtro ativo) |
| Modal e confirmação | `AppFeedback.confirmar`, `AppFeedback.confirmarExclusao`, `AppFeedback.informar`, `AppBottomSheet.abrir`, `BotaoExcluir` |
| Vazio / Erro / Confirmação | `EmptyState`, `ErrorState`, `SuccessState` |
| Outros | `AppCard`, `DetalhesCard`, `AcaoRapidaCard`, `TipoSelecaoCard`, `ProducaoCard`, `ItemPontuado`, `TimelineItem`, `MenuGrupo`/`MenuOpcao`, `PageBody`, `TelaFormulario`, `GradeResponsiva`, `FavosDecorativos` |

## Padrões reaproveitados

Cada comportamento que se repetia entre telas fica num lugar só:

| Padrão | Onde está | Quem usa |
| --- | --- | --- |
| Excluir com confirmação → sucesso → fechar → apagar | `AppFeedback.confirmarExclusao` | criatório, colônia, revisão, manejo, tarefa, produção |
| Botão vermelho "Excluir …" no fim da edição | `BotaoExcluir` | as 4 telas de edição com exclusão |
| Folha inferior com título e largura máxima | `AppBottomSheet.abrir` | agenda de tarefas, registrar atividade |
| Senha com cadeado e mostrar/ocultar | `CampoSenha` | login, cadastro, alterar senha, excluir conta |
| Faixa vermelha de erro | `AlertaErro` | telas de autenticação e de conta |
| Responsável sugerido ou digitado | `CampoResponsavel` | revisão, manejo |
| Preencher o formulário de edição uma vez | mixin `PreencherFormulario` (`preencher(store)`) | todos os formulários de cadastro/edição e Preferências |
| Carregando + erro do Firebase Auth | mixin `AcaoDeConta` (`executar`, `falha`, `carregando`) | editar perfil, alterar senha, excluir conta |
| Valor salvo fora da lista de opções | `CampoSelecao` e `ChipsSelecao` acrescentam o valor atual | edições de registros antigos |
| Data salva fora do intervalo permitido | `CampoData` amplia o intervalo para incluir o valor | edições de datas passadas/futuras |

Regra prática: se um trecho de interface aparece em duas telas, ele vira um widget em
`shared/widgets/` (exportado por `widgets.dart`); se é um comportamento de `State`,
vira um mixin em `shared/mixins/`.

## Dados

Login pelo **Firebase Authentication** e dados no **Cloud Firestore**, em
`usuarios/{uid}/...`, atualizados em tempo real. As telas só falam com o
`AppStore`. Ele recebe três serviços:

| Contrato | App real (`main.dart`) | Testes / demonstração |
| --- | --- | --- |
| `ServicoAutenticacao` | `FirebaseAuthService` | `AuthEmMemoria` |
| `BancoDeDados` | `FirestoreBancoDeDados` | `BancoEmMemoria` |
| `ServicoLembretes` | `LembretesLocais` | `LembretesEmMemoria` |

Regras do `AppStore`:

- Escritas geram o id com `novoId`, chamam `_gravar` (sem `await`) e retornam na hora;
  falhas chegam pelo stream `erros` (faixa vermelha no `app.dart`).
- Editar usa `Salvar(mesclar: true)`; apagar usa `Excluir`; mais de um documento vai
  num único lote.
- Exceções: `atualizarNome`, `alterarSenha` e `excluirConta` são `async` e lançam
  `FalhaAutenticacao`, porque a tela precisa mostrar o erro (senha atual errada etc.).

Detalhes do Firebase, das regras e das mensagens de erro em `docs/firebase.md`;
coleções e campos em `docs/banco-de-dados.md`.

## Revisão e status da colônia

A revisão grava todos os campos (responsável, força, rainha, cria, alimento, estado da
colmeia ou condição do ninho e da entrada, números e observações) em `atividades`.
Se for a revisão mais recente da colônia, ela atualiza a colônia: força, rainha,
detalhes, data da última revisão e **status** (`AppStore.statusAposRevisao`):

- força "Fraca", rainha "Não", cria "Sem cria" ou alimento "Baixa" → **Atenção**;
- nenhum desses problemas → **Ativa**;
- colônia **Inativa** continua Inativa.

O campo Responsável sugere o nome do usuário logado, quem já fez registros e "Equipe
IFMA", e tem a opção "Outro (digitar nome)".

## Lembretes de tarefas

- `LembretesLocais` usa `flutter_local_notifications` + `timezone` (Android e iOS).
  Na web e no desktop os métodos não fazem nada.
- O lembrete dispara no dia da tarefa, no horário das Preferências (padrão 8:00), em
  modo inexato (`inexactAllowWhileIdle`), que não exige a permissão de alarme exato.
- Agenda ao criar, reagenda ao editar ou reabrir, cancela ao concluir ou excluir.
  Ao receber as tarefas do banco e ao mudar o horário, o store refaz todos os
  lembretes (cobre alterações feitas em outro aparelho).
- A permissão de notificação (Android 13+ e iOS) é pedida uma vez, ao abrir o Início.

## Preferências

Gravadas no campo `preferencias` de `usuarios/{uid}`: horário dos lembretes, unidade
padrão de produção e tipo de criação. O tipo de criação (`TipoCriacao`) define
`AppStore.tiposVisiveis`: a escolha do tipo de criatório, os filtros de Criatórios e
Produção e os indicadores do Início mostram só o que se aplica.

## Produção

Os totais nunca somam massa com volume: `totaisPorUnidade` devolve `kg` (kg + g) e `L`
(L + ml) separados, exibidos como "120 kg • 0,5 L". A tela Produção tem também o
resumo por produto. A variação mensal considera apenas kg.

## Central de notificações

O sino do Início mostra quantos alertas existem e abre `NotificacoesScreen`. Os
alertas (`AppStore.alertas`) são calculados, não gravados: colônias em Atenção ou
Problema, tarefas atrasadas, tarefas de hoje e colônias (não inativas) sem revisão
há mais de 30 dias. Cada alerta abre a colônia ou a edição da tarefa.

## Idioma

`flutter_localizations` com `locale: pt-BR`: calendários, seletor de hora e textos do
Material em português.

## Como verificar

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d edge
```

Testes:

- `test/widget_test.dart`: login, cadastro, navegação, responsividade.
- `test/fluxos_test.dart`: editar e excluir (cascata), revisão e status, lembretes,
  agenda, produção por unidade, perfil, preferências, senha, excluir conta, alertas
  e as telas novas (inclusive sem overflow em 320 px).
- `test/modelos_test.dart`: `toMap`/`fromFirestore` de todos os modelos.
