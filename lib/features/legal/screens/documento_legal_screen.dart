import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../shared/widgets/widgets.dart';

/// Documentos exibidos pelo app.
enum DocumentoLegal { termos, privacidade }

/// Termos de uso e Política de privacidade do AbelhIFMA.
class DocumentoLegalScreen extends StatelessWidget {
  const DocumentoLegalScreen({super.key, required this.documento});

  final DocumentoLegal documento;

  /// Data da versão atual dos textos.
  static const atualizadoEm = '10 de dezembro de 2026';

  static const _termos = <(String, String)>[
    (
      '1. Sobre o AbelhIFMA',
      'O AbelhIFMA é um aplicativo acadêmico desenvolvido por estudantes do Instituto '
          'Federal do Maranhão (IFMA), na disciplina de Programação para Dispositivos Móveis. '
          'Ele ajuda a organizar apiários, meliponários, colônias, revisões, manejos, '
          'tarefas e registros de produção. O uso é gratuito.',
    ),
    (
      '2. Aceitação',
      'Ao criar uma conta ou usar o aplicativo, você concorda com estes Termos de uso e '
          'com a Política de privacidade. Se não concordar, não utilize o aplicativo.',
    ),
    (
      '3. Conta de acesso',
      'O cadastro é feito com nome, e-mail e senha. Você é responsável por manter sua '
          'senha em sigilo e pelas informações registradas na sua conta. Enviamos um e-mail '
          'de verificação no cadastro para confirmar que o endereço é seu.',
    ),
    (
      '4. Uso adequado',
      'O aplicativo deve ser usado para registrar informações reais da sua criação de '
          'abelhas. Não é permitido usá-lo para fins ilegais, tentar acessar dados de outras '
          'pessoas ou prejudicar o funcionamento do serviço.',
    ),
    (
      '5. Caráter acadêmico e limitações',
      'Por ser um projeto de ensino, o AbelhIFMA é oferecido "no estado em que se '
          'encontra", sem garantia de disponibilidade contínua, e pode ser alterado ou '
          'descontinuado ao fim do projeto. As informações e alertas do aplicativo apoiam o '
          'manejo, mas não substituem a avaliação de um técnico ou profissional habilitado. '
          'Recomendamos manter cópias próprias de dados importantes.',
    ),
    (
      '6. Serviços de terceiros',
      'O aplicativo usa o Firebase, do Google, para autenticação (Firebase Authentication) '
          'e armazenamento dos dados (Cloud Firestore). O uso desses serviços também está '
          'sujeito aos termos do Google.',
    ),
    (
      '7. Exclusão da conta',
      'Você pode excluir sua conta a qualquer momento em Perfil → Excluir conta. Todos os '
          'seus dados são apagados de forma definitiva.',
    ),
    (
      '8. Alterações',
      'Estes termos podem ser atualizados. A data da versão vigente aparece no início '
          'desta página. O uso continuado após uma alteração indica concordância.',
    ),
    (
      '9. Contato',
      'Dúvidas e solicitações podem ser enviadas à equipe do projeto ou ao professor '
          'responsável pela disciplina, pelos canais oficiais do IFMA.',
    ),
  ];

  static const _privacidade = <(String, String)>[
    (
      '1. Quem somos',
      'O AbelhIFMA é um projeto acadêmico de estudantes do Instituto Federal do Maranhão '
          '(IFMA). Esta política explica quais dados coletamos e como os usamos, conforme a '
          'Lei Geral de Proteção de Dados (LGPD, Lei nº 13.709/2018).',
    ),
    (
      '2. Dados que coletamos',
      '• Dados da conta: nome, e-mail e senha (a senha é guardada pelo Firebase '
          'Authentication de forma protegida e não fica visível para a equipe).\n'
          '• Dados que você registra: criatórios (nome, localização, município e estado), '
          'colônias, revisões, manejos, tarefas, produções e o nome de responsáveis.\n'
          '• Preferências: horário dos lembretes, unidade de produção e tipo de criação.\n'
          'Não coletamos localização por GPS, contatos, fotos nem dados de pagamento.',
    ),
    (
      '3. Para que usamos',
      'Os dados são usados apenas para o funcionamento do aplicativo: identificar você, '
          'mostrar e sincronizar seus registros entre aparelhos, calcular alertas e totais e '
          'agendar lembretes. Não vendemos, não compartilhamos para publicidade e não '
          'exibimos anúncios.',
    ),
    (
      '4. Onde os dados ficam',
      'Os dados são armazenados no Firebase (Google LLC), em servidores que podem estar '
          'fora do Brasil. As regras de segurança do banco permitem que cada usuário leia e '
          'grave somente os próprios dados. Uma cópia local pode ficar no aparelho para '
          'funcionar sem internet.',
    ),
    (
      '5. Notificações',
      'Os lembretes de tarefas são notificações locais agendadas no próprio aparelho, '
          'mediante sua permissão. Você pode desativá-los em cada tarefa ou nas '
          'configurações do sistema.',
    ),
    (
      '6. Seus direitos',
      'Você pode consultar e corrigir seus dados no próprio aplicativo, alterar seu nome '
          'e sua senha, e excluir sua conta em Perfil → Excluir conta, o que apaga '
          'definitivamente todos os seus registros. Também pode solicitar informações sobre '
          'o tratamento dos seus dados à equipe do projeto.',
    ),
    (
      '7. Retenção',
      'Os dados ficam guardados enquanto a conta existir ou até o encerramento do '
          'projeto acadêmico. Ao excluir a conta, eles são apagados imediatamente do banco.',
    ),
    (
      '8. Segurança',
      'Usamos conexão criptografada, autenticação do Firebase e regras de acesso por '
          'usuário. Nenhum sistema é totalmente imune a falhas; por isso, use uma senha forte '
          'e exclusiva.',
    ),
    (
      '9. Contato',
      'Para dúvidas sobre privacidade, fale com a equipe do projeto ou com o professor '
          'responsável pela disciplina, pelos canais oficiais do IFMA.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final termos = documento == DocumentoLegal.termos;
    final secoes = termos ? _termos : _privacidade;
    return Scaffold(
      appBar: AppHeader.voltar(
        titulo: termos ? 'Termos de uso' : 'Política de privacidade',
        subtitulo: 'Atualizado em $atualizadoEm',
      ),
      body: PageBody(
        children: [
          InfoBanner(
            icone: termos ? Icons.description_outlined : Icons.verified_user_outlined,
            tom: TomVisual.verde,
            negrito: true,
            texto: 'AbelhIFMA • projeto acadêmico do IFMA',
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (titulo, texto) in secoes) ...[
            Text(titulo, style: AppTextStyles.cardTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(texto, style: AppTextStyles.body),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
      ),
    );
  }
}
