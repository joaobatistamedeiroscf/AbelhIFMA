import 'package:abelhifma/app/app.dart';
import 'package:abelhifma/app/routes/app_routes.dart';
import 'package:abelhifma/data/app_store.dart';
import 'package:abelhifma/features/auth/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Os testes usam AppStore.demonstracao(): autenticação e banco em memória,
// com a conta de demonstração e os dados de exemplo. Nada acessa o Firebase.

Widget appNoLogin() => AbelhIFMA(store: AppStore.demonstracao(), initialRoute: AppRoutes.login);

Widget appLogado() =>
    AbelhIFMA(store: AppStore.demonstracao(logado: true), initialRoute: AppRoutes.home);

Finder campo(String nome) => find.descendant(
      of: find.byKey(ValueKey(nome)),
      matching: find.byType(TextFormField),
    );

Future<void> preencher(WidgetTester tester, {String? email, String? senha}) async {
  await tester.enterText(campo('email'), email ?? LoginScreen.emailDemo);
  await tester.enterText(campo('senha'), senha ?? LoginScreen.senhaDemo);
}

/// Avança o tempo da autenticação simulada (1 s) e espera a navegação.
Future<void> aguardarAuth(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void usarTela(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Splash', () {
    testWidgets('Sem login salvo, segue para o login', (tester) async {
      await tester.pumpWidget(AbelhIFMA(store: AppStore.demonstracao()));
      expect(find.text('Gestão de Apiários, Meliponários e Colônias'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Bem-vindo ao AbelhIFMA'), findsOneWidget);
    });

    testWidgets('Com login salvo, segue direto para o Início', (tester) async {
      await tester.pumpWidget(AbelhIFMA(store: AppStore.demonstracao(logado: true)));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Olá, João! 👋'), findsOneWidget);
    });
  });

  group('Login', () {
    testWidgets('Valida campos vazios e formato de e-mail', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      expect(find.text('Informe seu e-mail.'), findsOneWidget);
      expect(find.text('Informe sua senha.'), findsOneWidget);
      await tester.enterText(campo('email'), 'email-invalido');
      await tester.pumpAndSettle();
      expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    });

    testWidgets('Mostrar e ocultar senha preserva o texto digitado', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await tester.enterText(campo('senha'), 'minha-senha');
      final editable = find.descendant(
        of: find.byKey(const ValueKey('senha')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(editable).obscureText, isTrue);
      await tester.tap(find.byTooltip('Mostrar senha'));
      await tester.pump();
      expect(tester.widget<EditableText>(editable).obscureText, isFalse);
      expect(tester.widget<EditableText>(editable).controller.text, 'minha-senha');
    });

    testWidgets('Carregamento bloqueia envio e senha errada mostra o erro', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await preencher(tester, senha: 'errada');
      await tester.tap(find.text('Entrar'));
      await tester.pump();
      expect(find.text('Entrando…'), findsOneWidget);
      final botao = find.ancestor(
        of: find.text('Entrando…'),
        matching: find.byType(ElevatedButton),
      );
      expect(tester.widget<ElevatedButton>(botao).onPressed, isNull);
      expect(tester.widget<TextFormField>(campo('email')).enabled, isFalse);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Senha incorreta.'), findsOneWidget);
      expect(find.text('Verifique a senha.'), findsOneWidget);

      // Ao corrigir a senha o erro some, e o login segue para o Início.
      await tester.enterText(campo('senha'), LoginScreen.senhaDemo);
      await tester.pumpAndSettle();
      expect(find.text('Senha incorreta.'), findsNothing);
      await tester.tap(find.text('Entrar'));
      await aguardarAuth(tester);
      expect(find.text('Olá, João! 👋'), findsOneWidget);
    });

    testWidgets('E-mail sem conta mostra o erro no campo de e-mail', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await preencher(tester, email: 'ninguem@ifma.edu.br');
      await tester.tap(find.text('Entrar'));
      await aguardarAuth(tester);
      expect(find.text('Não encontramos uma conta com este e-mail.'), findsOneWidget);
      expect(find.text('Verifique o e-mail informado.'), findsOneWidget);
    });

    testWidgets('Enter envia e normaliza o e-mail', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await preencher(tester, email: '  JOAO.SILVA@IFMA.EDU.BR  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await aguardarAuth(tester);
      expect(find.text('Olá, João! 👋'), findsOneWidget);
    });

    testWidgets('Sair durante o carregamento não gera erros', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await preencher(tester);
      await tester.tap(find.text('Entrar'));
      await tester.pump();
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Links abrem recuperação de senha e cadastro', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await tester.tap(find.text('Esqueci minha senha'));
      await tester.pumpAndSettle();
      expect(find.text('Enviar instruções'), findsOneWidget);
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Criar conta'));
      await tester.tap(find.text('Criar conta'));
      await tester.pumpAndSettle();
      expect(find.text('Crie sua conta'), findsOneWidget);
    });
  });

  group('Cadastro', () {
    Future<void> preencherCadastro(WidgetTester tester, String email) async {
      await tester.ensureVisible(find.text('Criar conta'));
      await tester.tap(find.text('Criar conta'));
      await tester.pumpAndSettle();
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'Maria Souza');
      await tester.enterText(campos.at(1), email);
      await tester.enterText(campos.at(2), 'SenhaForte1');
      await tester.enterText(campos.at(3), 'SenhaForte1');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.ensureVisible(find.text('Criar conta'));
      await tester.tap(find.text('Criar conta'));
      await aguardarAuth(tester);
    }

    testWidgets('E-mail já cadastrado mostra o erro', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await preencherCadastro(tester, LoginScreen.emailDemo);
      expect(
        find.text('Este e-mail já está cadastrado. Entre ou recupere sua senha.'),
        findsOneWidget,
      );
    });

    testWidgets('Conta nova entra no Início vazio e oferece dados de exemplo', (tester) async {
      await tester.pumpWidget(appNoLogin());
      await preencherCadastro(tester, 'maria@ifma.edu.br');
      expect(find.text('Olá, Maria! 👋'), findsOneWidget);
      expect(find.text('Sua conta ainda está vazia'), findsOneWidget);

      await tester.tap(find.text('Sua conta ainda está vazia'));
      await tester.pumpAndSettle();
      // O nome aparece no card do criatório e nas tarefas vinculadas a ele.
      expect(find.text('Apiário São José'), findsWidgets);
      expect(find.text('Sua conta ainda está vazia'), findsNothing);
    });
  });

  group('Navegação principal', () {
    testWidgets('Barra inferior troca de aba e mantém a pilha de cada aba', (tester) async {
      await tester.pumpWidget(appLogado());
      await tester.pumpAndSettle();
      expect(find.text('Olá, João! 👋'), findsOneWidget);

      await tester.tap(find.text('Criatórios').last);
      await tester.pumpAndSettle();
      expect(find.text('Meus criatórios'), findsOneWidget);

      // Abre o detalhe dentro da aba: a barra inferior continua visível.
      await tester.tap(find.text('Meliponário IFMA'));
      await tester.pumpAndSettle();
      expect(find.text('Atividades recentes'), findsOneWidget);

      // Vai para Tarefas e volta: o detalhe continua aberto na aba Criatórios.
      await tester.tap(find.text('Tarefas').last);
      await tester.pumpAndSettle();
      expect(find.text('Semana atual'), findsOneWidget);
      await tester.tap(find.text('Criatórios').last);
      await tester.pumpAndSettle();
      expect(find.text('Atividades recentes'), findsOneWidget);
    });

    testWidgets('Cadastra um novo apiário pelo fluxo completo', (tester) async {
      await tester.pumpWidget(appLogado());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('+ Novo criatório'));
      await tester.tap(find.text('+ Novo criatório'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continuar'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Novo apiário'), findsOneWidget);

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'Apiário Teste');
      await tester.enterText(campos.at(1), 'Sítio Esperança');
      await tester.enterText(campos.at(2), 'Bacabal');
      await tester.ensureVisible(find.text('Salvar apiário'));
      await tester.tap(find.text('Salvar apiário'));
      await tester.pumpAndSettle();

      expect(find.text('Apiário salvo com sucesso.'), findsOneWidget);
      expect(find.text('Apiário Teste'), findsOneWidget);
    });

    testWidgets('Concluir tarefa grava no banco e atualiza a tela', (tester) async {
      await tester.pumpWidget(appLogado());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tarefas').last);
      await tester.pumpAndSettle();

      int concluidas() =>
          find.byWidgetPredicate((w) => w is Checkbox && w.value == true).evaluate().length;
      final antes = concluidas();
      expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isFalse);
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(concluidas(), antes + 1);
    });

    testWidgets('Perfil remove e recarrega os dados de exemplo', (tester) async {
      await tester.pumpWidget(appLogado());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Remover dados de exemplo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();
      expect(find.text('Carregar dados de exemplo'), findsOneWidget);

      await tester.tap(find.text('Início').last);
      await tester.pumpAndSettle();
      expect(find.text('Sua conta ainda está vazia'), findsOneWidget);

      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carregar dados de exemplo'));
      await tester.pumpAndSettle();
      expect(find.text('Remover dados de exemplo'), findsOneWidget);
    });

    testWidgets('Sair volta para o login', (tester) async {
      await tester.pumpWidget(appLogado());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sair'));
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sair').last);
      await tester.pumpAndSettle();
      expect(find.text('Bem-vindo ao AbelhIFMA'), findsOneWidget);
    });
  });

  group('Responsividade', () {
    for (final tamanho in const [Size(320, 568), Size(390, 844), Size(1440, 900)]) {
      testWidgets('Login e Início sem overflow em ${tamanho.width} x ${tamanho.height}',
          (tester) async {
        usarTela(tester, tamanho);
        await tester.pumpWidget(appNoLogin());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Desmonta o app para que a nova rota inicial seja aplicada.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(appLogado());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Olá, João! 👋'), findsOneWidget);
      });
    }
  });
}
