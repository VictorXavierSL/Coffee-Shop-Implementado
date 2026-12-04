/// Textos 1.0 dos Termos de Uso, da Política de Privacidade e dos Créditos (spec 021-A, research
/// R1 e R4), vigentes desde 2026-12-02. Texto puro: linhas com `## ` viram subtítulo e linhas com
/// `- ` viram item; nada é interpretado como HTML ou link (FR-014).
///
/// Não são aconselhamento jurídico: o sistema é um projeto de estudo. Trechos que dependem de
/// specs futuras (cancelamento da 017, avaliações da 019, mapa da 008, sons da 012) entram na
/// onda delas, com uma versão nova (regra 3 do `specs/ONDAS.md`).
abstract final class LegalTexts {
  static final effectiveAt = DateTime.utc(2026, 12, 2);
  static const version = '1.0';

  /// Política de Privacidade versão 2.0 (021-B, B-1 aprovado em 2026-12-03): baixar meus dados e
  /// excluir a conta. O seed já nasce com ela e com o aceite das contas de demonstração.
  static const privacyVersion = '3.0'; // 028 E-1: localização do entregador e guarda do chat (029)
  static const privacyChanges =
      'Explicamos como usamos a localização do entregador durante as entregas e por quanto tempo guardamos as mensagens do chat da entrega.';

  static const termsTitle = 'Termos de Uso';
  static const privacyTitle = 'Política de Privacidade';
  static const creditsTitle = 'Créditos';

  static const terms = '''Estes termos explicam como usar o Coffee Shop. Ao criar a conta ou entrar pela primeira vez com Google ou Apple, você concorda com eles.

## Projeto de estudo
- O Coffee Shop é um projeto de estudo da disciplina Mobile II, sem fim financeiro nem comercial.
- Pagamentos, Pix, cartões, e-mails, Google, Apple e nota fiscal são simulados. Nada é cobrado e nenhum café é entregue de verdade.
- Este texto é de demonstração e não é aconselhamento jurídico.

## Sua conta
- Você entra com e-mail ou nome de usuário e senha, ou com Google ou Apple (simulados).
- A senha precisa ter de 8 a 72 caracteres, com ao menos uma letra e um número.
- Depois de 5 senhas erradas seguidas, a conta fica bloqueada por 15 minutos. Muitas tentativas do mesmo lugar também são bloqueadas por um tempo.
- O aparelho pode lembrar a sua conta por até 30 dias. "Sair" e "Trocar de conta" fazem o aparelho esquecer a conta.
- Se esquecer a senha, peça um código de 6 dígitos. Ele vale por 15 minutos e só uma vez.

## Pedidos e entrega
- Entregamos apenas no município de Palmas - TO, do Plano Diretor ao Taquaralto.
- Para pedir, você precisa ter um endereço cadastrado. O CEP é conferido pelo servidor.
- Os preços são em real (R\$). Os pagamentos aceitos são Pix, cartão de crédito e cartão de débito, todos simulados.

## Busca e catálogo
- A busca procura no nome e na descrição curta dos cafés. O que você digita é tratado só como texto.

## Mudanças nestes termos
- Quando os Termos ou a Política mudarem, mostraremos o que mudou e pediremos um novo aceite antes de continuar. Se você não aceitar, a conta é desconectada.''';

  static const privacy = '''Esta política explica quais dados o Coffee Shop guarda e por quê.

## O que guardamos
- Nome, nome de usuário, e-mail e a foto de perfil, se você enviar uma.
- A senha só como um resumo protegido (bcrypt). Ninguém consegue ler a senha.
- O endereço de entrega em Palmas - TO e os pedidos feitos.
- Quando e qual versão destes textos você aceitou.

## Cartões e pagamentos
- Os pagamentos são simulados. Nenhum número de cartão completo é guardado.

## Aparelho e sessão
- A sessão vale por até 24 horas e fica só na memória do app.
- Para lembrar a conta, o servidor guarda um lembrete do aparelho: na web, num cookie protegido que nenhum script lê; no celular, no cofre seguro do sistema.

## Serviços de terceiros
- O CEP digitado é consultado pelo servidor no ViaCEP, um serviço gratuito. Só o CEP é enviado.

## Entregas, localização e chat
- A localização do entregador é usada só durante as entregas dele, para guiar o caminho e mostrar ao cliente onde o pedido está. O trajeto é apagado 24 horas depois de a entrega terminar.
- O cliente nunca tem a localização dele enviada: o mapa usa o endereço cadastrado.
- Enquanto a entrega está em andamento, o entregador vê só o seu primeiro nome, o endereço e os itens. Depois, só a data, o bairro e o resultado.
- As mensagens do chat da entrega são guardadas por 6 meses e podem ser lidas pela loja em caso de problema na entrega.

## Com quem compartilhamos
- Com ninguém. É um projeto de estudo e os dados ficam no servidor de demonstração.

## Seus direitos
- Você pode ver e corrigir seus dados no app (Perfil, "Editar perfil").
- Baixar meus dados: no Perfil, um arquivo JSON com o seu perfil, endereço, cartões (só bandeira, 4 últimos dígitos, nome e validade), pedidos, pagamentos, avaliações, favoritos, notificações, cupons e aceites. Pede a sua senha; um arquivo por hora.
- Excluir conta: no Perfil. Apaga perfil, foto, nome de usuário, endereço, cartões, favoritos, notificações, cupons, sessões e aparelhos lembrados. Ficam os pedidos e as notas fiscais, sem o seu nome, e as avaliações, como "Cliente". Com pedido em andamento, a exclusão espera a entrega ou o cancelamento.''';

  static const cancellationTitle = 'Políticas de cancelamento e reembolso';

  /// 017 R5: `{{taxa}}` é trocado pela taxa configurada ao servir o texto. Demonstração.
  static const cancellation = '''Demonstração: nenhum valor é cobrado nem devolvido de verdade. Estas regras mostram como o cancelamento funcionaria.

## Quando dá para cancelar
- Pelo detalhamento do pedido, enquanto ele estiver em "Pedido confirmado", "Preparação" ou "Aguardando entregador".
- Depois que o pedido sai para entrega (ou fica pronto para retirada), não dá mais para cancelar pelo app.

## Quanto volta
- Antes do preparo começar: 100% do valor pago pelos produtos.
- Depois que o preparo começou: o valor pago pelos produtos menos {{taxa}}% (taxa de cancelamento).
- A taxa de entrega não é devolvida no cancelamento pelo cliente.
- O valor é calculado sobre o que você pagou, já com o desconto do cupom. O cupom usado volta para a sua carteira, se ainda estiver no prazo.

## Como o reembolso acontece
- Ao cancelar, o banco confirma o cancelamento ("Processando o cancelamento…").
- Depois, toque em "Solicitar reembolso". O valor volta pela mesma forma de pagamento: no cartão usado ou na chave Pix de origem.

## Cancelamentos pela entrega
- Se o entregador não encontrar você ou se o pedido for recusado na porta, o pedido é cancelado pela loja e o reembolso segue as mesmas regras.
- Em caso de dúvida, a loja pode decidir devolver o valor todo, incluindo a entrega.''';

  static const credits = '''O Coffee Shop é um projeto de estudo, sem fim financeiro nem comercial, e serve apenas como ferramenta de estudo. Pagamentos, Pix, cartões, e-mails e nota fiscal são simulados e nada é cobrado.

## Agradecimentos
- Ao professor Malfate, da disciplina Mobile II.
- Aos autores do arquivo Figma original "Coffee Shop Mobile App Design" (Figma Community), ponto de partida visual. O padrão visual do app é a prévia 04 do projeto.
- Ao dono do repositório no GitHub, VictorXavierSL.

## Serviços
- ViaCEP (viacep.com.br): consulta gratuita de CEP, feita pelo servidor, com os resultados guardados para não repetir consultas.

## Pacotes de terceiros
- Flutter e Dart (BSD-3).
- http, crypto, shelf e shelf_router (BSD-3), da equipe do Dart.
- postgres (MIT) e bcrypt (BSD-3), no servidor.
- yaml (MIT), para ler o contrato da API nos testes.
- image_picker (BSD-3), da equipe do Flutter, para a foto de perfil.
- flutter_secure_storage (BSD-3), para guardar o lembrete do aparelho no celular.
- google_fonts (BSD-3) e a fonte Sora (SIL Open Font License 1.1).

## Próximas versões
- Mapa, sons e os demais serviços entram nesta lista na onda em que forem usados.''';
}
