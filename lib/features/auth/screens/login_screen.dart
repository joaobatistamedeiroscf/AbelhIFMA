import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/validators.dart';
import '../../../data/app_scope.dart';
import '../../../data/app_store.dart';
import '../../../data/mock/mock_data.dart';
import '../../../data/services/servico_autenticacao.dart';
import '../../../shared/widgets/widgets.dart';
import '../widgets/alerta_auth.dart';
import '../widgets/auth_icon.dart';
import '../widgets/auth_layout.dart';

/// 02 — Login (estados Vazio, Preenchido, Senha incorreta e Carregando).
///
/// Autentica pelo Firebase Auth (ou pela conta em memória no modo
/// demonstração) e mostra o erro real retornado.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  // Conta do modo demonstração (usada nos testes).
  static const emailDemo = 'joao.silva@ifma.edu.br';
  static const senhaDemo = AppStore.senhaDemo;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  bool _ocultarSenha = true;
  bool _carregando = false;
  FalhaAutenticacao? _falha;

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  void _limparErro(String _) {
    if (_falha != null) setState(() => _falha = null);
  }

  /// Destaque curto no campo; a mensagem completa fica no alerta abaixo.
  String? _erroDoCampo(CampoAuth campo) => _falha?.campo == campo
      ? (campo == CampoAuth.email ? 'Verifique o e-mail informado.' : 'Verifique a senha.')
      : null;

  Future<void> _entrar() async {
    // A trava também impede envios repetidos pela tecla Enter.
    if (_carregando || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _carregando = true;
      _falha = null;
    });

    try {
      await AppScope.read(context).entrar(_emailController.text, _senhaController.text);
      if (!mounted) return;
      _senhaController.clear();
      context.reiniciarEm(AppRoutes.home);
    } on FalhaAutenticacao catch (falha) {
      _mostrarFalha(falha);
    } catch (_) {
      _mostrarFalha(const FalhaAutenticacao('Não foi possível entrar. Tente novamente.'));
    }
  }

  void _mostrarFalha(FalhaAutenticacao falha) {
    if (!mounted) return;
    setState(() {
      _carregando = false;
      _falha = falha;
    });
  }

  @override
  Widget build(BuildContext context) {
    final demonstracao = AppScope.of(context).modoDemonstracao;
    return AuthLayout(
      titulo: 'Bem-vindo ao AbelhIFMA',
      subtitulo: 'Gerencie seus criatórios de forma simples e organizada.',
      children: [
        AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CaixaDeTexto(
                  key: const ValueKey('email'),
                  label: 'E-mail',
                  hint: 'seuemail@exemplo.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  prefixIcon: const AuthIcon(AppAssets.iconeEmail),
                  enabled: !_carregando,
                  validator: Validators.email,
                  errorText: _erroDoCampo(CampoAuth.email),
                  onChanged: _limparErro,
                ),
                const SizedBox(height: AppSpacing.md),
                CaixaDeTexto(
                  key: const ValueKey('senha'),
                  label: 'Senha',
                  hint: 'Digite sua senha',
                  controller: _senhaController,
                  obscureText: _ocultarSenha,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  prefixIcon: const AuthIcon(AppAssets.iconeCadeado),
                  suffixIcon: IconButton(
                    tooltip: _ocultarSenha ? 'Mostrar senha' : 'Ocultar senha',
                    onPressed: _carregando
                        ? null
                        : () => setState(() => _ocultarSenha = !_ocultarSenha),
                    icon: Icon(
                      _ocultarSenha ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.textoSecundario,
                    ),
                  ),
                  enabled: !_carregando,
                  errorText: _erroDoCampo(CampoAuth.senha),
                  validator: (valor) =>
                      valor == null || valor.isEmpty ? 'Informe sua senha.' : null,
                  onChanged: _limparErro,
                  onFieldSubmitted: (_) => _entrar(),
                ),
                if (_falha != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AlertaAuth(_falha!.mensagem),
                ],
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _carregando ? null : () => context.abrirTelaCheia(AppRoutes.recuperarSenha),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              textStyle: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
            ),
            child: const Text('Esqueci minha senha'),
          ),
        ),
        AppButton(
          rotulo: 'Entrar',
          rotuloCarregando: 'Entrando…',
          carregando: _carregando,
          onPressed: _entrar,
        ),
        const SizedBox(height: 18),
        const _DivisorOu(),
        const SizedBox(height: 18),
        AppButton(
          rotulo: 'Criar conta',
          variante: VarianteBotao.secundario,
          onPressed: _carregando ? null : () => context.abrirTelaCheia(AppRoutes.cadastro),
        ),
        if (demonstracao) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Demonstração: ${MockData.usuarioDemo.email} • ${LoginScreen.senhaDemo}',
            textAlign: TextAlign.center,
            style: AppTextStyles.label,
          ),
        ],
      ],
    );
  }
}

class _DivisorOu extends StatelessWidget {
  const _DivisorOu();

  @override
  Widget build(BuildContext context) => const Row(
        children: [
          Expanded(child: Divider()),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text('ou', style: AppTextStyles.caption),
          ),
          Expanded(child: Divider()),
        ],
      );
}
