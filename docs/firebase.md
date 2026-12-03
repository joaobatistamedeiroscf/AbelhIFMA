# Firebase no AbelhIFMA

O app usa **Firebase Authentication** (e-mail e senha) e **Cloud Firestore**.

## Configuração (uma vez por máquina/projeto)

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli

# Na pasta do projeto:
flutterfire configure        # gera lib/firebase_options.dart
flutter pub get
flutter run -d edge
```

No console do Firebase (console.firebase.google.com):

1. **Authentication → Método de login → E-mail/senha**: ativar.
2. **Firestore Database → Criar banco de dados** (região sugerida: `southamerica-east1`).
3. **Firestore → Regras**: cole o conteúdo de `firestore.rules` (na raiz do projeto) e publique.

> Sem o passo 2 ou 3, ao salvar aparece "Sem permissão para salvar. Confira as regras do Firestore."

## Estrutura dos dados

```
usuarios/{uid}                       perfil: nome, email, papel, criadoEm
usuarios/{uid}/criatorios/{id}       nome, tipo, localizacao, municipio, estado...
usuarios/{uid}/colonias/{id}         criatorioId, identificacao, especie, status, detalhes...
usuarios/{uid}/atividades/{id}       coloniaId, tipo (revisao|manejo), titulo, descricao, data
usuarios/{uid}/tarefas/{id}          titulo, data, prioridade, concluida, criatorioId, coloniaId
usuarios/{uid}/producoes/{id}        criatorioId, coloniaId, produto, quantidade, unidade, data
```

Cada modelo em `lib/data/models/` tem `toMap()` (o que é gravado) e
`fromFirestore(id, dados)` (leitura tolerante a campos ausentes).

## Como o código está organizado

```
lib/data/
├── app_store.dart                       estado do app (as telas só falam com ele)
├── services/
│   ├── servico_autenticacao.dart        contrato + FalhaAutenticacao (erro traduzido)
│   ├── banco_de_dados.dart              contrato: observar / gravar / novoId
│   ├── firebase/
│   │   ├── firebase_auth_service.dart   Firebase Auth + tradução dos códigos de erro
│   │   └── firestore_banco_de_dados.dart Cloud Firestore (lotes, Timestamp → DateTime)
│   └── memoria/                         mesmas interfaces em memória (testes/demonstração)
```

- `main.dart` inicializa o Firebase e cria `AppStore(auth: FirebaseAuthService(), banco: FirestoreBancoDeDados())`.
- O `AppStore` ouve as coleções do usuário em tempo real: o que for salvo em um
  aparelho aparece nos outros. No Android/iOS, gravações feitas sem internet ficam
  na fila e são enviadas depois.
- Erros de gravação aparecem como uma faixa vermelha em qualquer tela.
- Os testes (`flutter test`) usam `AppStore.demonstracao()` e não acessam o Firebase.

## Mensagens de erro do login

| Código do Firebase | Mensagem exibida |
| --- | --- |
| `wrong-password` | Senha incorreta. |
| `user-not-found` | Não encontramos uma conta com este e-mail. |
| `invalid-credential` | E-mail ou senha incorretos. |
| `email-already-in-use` | Este e-mail já está cadastrado. Entre ou recupere sua senha. |
| `weak-password` | Senha fraca. Use pelo menos 8 caracteres, com letras e números. |
| `invalid-email` | O e-mail informado não é válido. |
| `too-many-requests` | Muitas tentativas seguidas. Aguarde alguns minutos… |
| `network-request-failed` | Sem conexão com a internet. Verifique sua rede. |
| `operation-not-allowed` | Login por e-mail e senha não está ativado no Firebase. |

Projetos novos do Firebase vêm com a **proteção contra enumeração de e-mails**
ativada. Com ela, o Firebase não informa se o erro foi no e-mail ou na senha e
devolve sempre `invalid-credential` ("E-mail ou senha incorretos."). Para exibir
"Senha incorreta." e "Não encontramos uma conta…" separadamente, desative em
**Authentication → Configurações → Ações do usuário → Proteção contra enumeração
de e-mails**. Isso facilita descobrir quais e-mails têm conta, então avalie antes.

## Dados de exemplo

- Conta nova: o Início mostra "Sua conta ainda está vazia". Um toque grava os dados do protótipo.
- **Perfil → Carregar / Remover dados de exemplo** faz o mesmo e permite apagá-los.
- Os documentos de exemplo têm id começando com `exemplo-`; "Remover" apaga só esses.
