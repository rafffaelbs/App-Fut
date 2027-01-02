import '../app/app_features.dart';

/// Fonte única da tela "Novidades" (empacotada no app: o Peladex não tem
/// internet). Texto para quem joga; o detalhe técnico fica no CHANGELOG.md.
///
/// Cada item diz em quais distribuições aparece. Item do Peladex não pode citar
/// nada que só existe no app pessoal (há teste para isso).
enum NewsApp { pessoal, peladex, site }

NewsApp newsAppFor(AppFeatures features) {
  if (features.isReadOnly) return NewsApp.site;
  return features.hasAuth ? NewsApp.pessoal : NewsApp.peladex;
}

/// Documento técnico de cada distribuição; `null` esconde o cartão.
/// O Peladex ganha o seu quando tiver repositório próprio (TW4/TW9): o
/// CHANGELOG atual fala também do app pessoal.
String? technicalDocUrl(NewsApp app) => switch (app) {
  NewsApp.pessoal || NewsApp.site =>
    'https://github.com/rafffaelbs/App-Fut/blob/main/CHANGELOG.md',
  NewsApp.peladex => null,
};

const _todos = {NewsApp.pessoal, NewsApp.peladex, NewsApp.site};
const _apps = {NewsApp.pessoal, NewsApp.peladex};
const _online = {NewsApp.pessoal, NewsApp.site};
const _pessoal = {NewsApp.pessoal};
const _peladex = {NewsApp.peladex};
const _site = {NewsApp.site};

class NewsItem {
  final String text;
  final Set<NewsApp> apps;
  const NewsItem(this.text, this.apps);
}

class NewsRelease {
  final String title;
  final String? period;
  final List<NewsItem> items;
  const NewsRelease({required this.title, this.period, required this.items});
}

/// Versões de uma distribuição, já filtradas (da mais nova para a mais antiga).
class AppNews {
  final String title;
  final String? period;
  final List<String> items;
  const AppNews({required this.title, this.period, required this.items});
}

List<AppNews> newsFor(NewsApp app) {
  final result = <AppNews>[];
  for (final release in _releases) {
    final items = [
      for (final item in release.items)
        if (item.apps.contains(app)) item.text,
    ];
    if (items.isEmpty) continue;
    result.add(
      AppNews(title: release.title, period: release.period, items: items),
    );
  }
  return result;
}

const _releases = <NewsRelease>[
  NewsRelease(
    title: 'Atualização de 02/01/2027',
    period: 'janeiro de 2027',
    items: [
      NewsItem(
        'O app pessoal agora se chama Peladex PRO. Seus dados, grupos e '
        'configurações continuam os mesmos.',
        _pessoal,
      ),
      NewsItem(
        '4 cores novas nos temas: Preto e branco, Petróleo, Dourado e Laranja.',
        _todos,
      ),
      NewsItem(
        '3 estilos novos nos temas: Figurinha, Jornal e Vidro.',
        _todos,
      ),
      NewsItem(
        'Nova opção de uniforme "Com camisa" para deixar os times com a cara '
        'da pelada.',
        _apps,
      ),
      NewsItem(
        'O administrador pode salvar o uniforme padrão do grupo no Peladex PRO.',
        _pessoal,
      ),
    ],
  ),
  NewsRelease(
    title: 'Versão 1.4.0',
    period: 'janeiro de 2027',
    items: [
      NewsItem(
        'Entrar com Google no login e no cadastro, mantendo e-mail e senha.',
        _online,
      ),
      NewsItem(
        'Quem já tinha conta com e-mail e senha pode conectar o Google pelo '
        'aviso na tela inicial ou nas Configurações.',
        _pessoal,
      ),
      NewsItem(
        'Novas telas de entrada, cadastro, completar nome, entrar com código e '
        'estado fixo "Aguardando aprovação".',
        _pessoal,
      ),
      NewsItem(
        'Votação de notas da comunidade pelo app e pelo site: um jogador por '
        'vez, 6 notas de 0 a 100, observação opcional e opção de pular.',
        _online,
      ),
      NewsItem(
        'Gerenciar votação nas Configurações para o responsável abrir, '
        'acompanhar, fechar e baixar os votos em arquivos .csv.',
        _pessoal,
      ),
      NewsItem(
        'Botão "Entrar" no topo do site para votar nas notas e pedir entrada '
        'com código, mantendo a tela inicial e a retrospectiva abertas pelo link.',
        _site,
      ),
    ],
  ),
  NewsRelease(
    title: 'Versão 1.3.0',
    period: 'janeiro de 2027',
    items: [
      NewsItem(
        'Abre direto no último grupo usado, com um menu novo para trocar, '
        'criar ou editar grupos.',
        _pessoal,
      ),
      NewsItem(
        'Tela sempre ligada enquanto a partida está aberta (pode desligar nas '
        'Configurações).',
        _apps,
      ),
      NewsItem(
        'Modo placar: números gigantes e cronômetro na tela, para deixar o '
        'celular na beira da quadra.',
        _apps,
      ),
      NewsItem(
        'Trocar jogadores entre os dois times em um toque, com opção de '
        'Desfazer.',
        _apps,
      ),
      NewsItem(
        'Colar a lista do WhatsApp para marcar os confirmados e registrar a '
        'chegada na quadra na hora.',
        _apps,
      ),
      NewsItem(
        'Controle de pagamento da pelada com Pix Copia e Cola e lista de quem '
        'pagou ou falta pagar.',
        _pessoal,
      ),
      NewsItem(
        'Controle de pagamento da pelada com Pix Copia e Cola, incluído no '
        'backup.',
        _peladex,
      ),
      NewsItem(
        'Som de gol local para os jogadores (salvo no backup).',
        _peladex,
      ),
      NewsItem(
        'Opção no sorteio para evitar duplas repetidas das últimas peladas.',
        _apps,
      ),
      NewsItem(
        'Dá para apagar uma partida só pelo histórico, sem mexer nas outras.',
        _apps,
      ),
      NewsItem(
        'Novo resumo da pelada: mais direto e sem placares de cada partida, '
        'com opção "Completo" ao compartilhar texto para o WhatsApp, imagem e '
        'cartão para stories.',
        _apps,
      ),
      NewsItem(
        'Resumo e compartilhamento da pelada atualizados.',
        _site,
      ),
      NewsItem(
        'Retrospectiva do ano do grupo e de cada jogador, com botão na tela '
        'inicial, tutorial "Como funciona" e cartão para stories.',
        _apps,
      ),
      NewsItem(
        'Retrospectiva do ano do grupo e de qualquer jogador (com busca por '
        'nome, sem precisar de login), botão na tela inicial, tutorial "Como '
        'funciona" e opção de compartilhar ou baixar a imagem direto pelo '
        'navegador.',
        _site,
      ),
      NewsItem(
        'Fila de agora atualizando sozinha a cada 30 segundos.',
        _pessoal,
      ),
      NewsItem(
        'Fila de agora atualizando sozinha a cada 60 segundos.',
        _site,
      ),
      NewsItem(
        'Importar notas por arquivo .csv, com conferência antes de aplicar.',
        _pessoal,
      ),
      NewsItem(
        'Importar notas por arquivo .csv, com planilha modelo para enviar aos '
        'amigos.',
        _peladex,
      ),
      NewsItem(
        'Backup mais claro: aviso para salvar no Google Drive, data do último '
        'backup e lembrete após 14 dias.',
        _peladex,
      ),
    ],
  ),
  NewsRelease(
    title: 'Atualização de 01/01/2027',
    items: [
      NewsItem(
        'Foto própria do jogador: escolha da galeria e ajuste o recorte quadrado.',
        _apps,
      ),
      NewsItem(
        'Compartilhe a carta do jogador como imagem direto da tela do jogador.',
        _apps,
      ),
      NewsItem(
        'Boas-vindas no primeiro uso com escolha do tema do app.',
        _apps,
      ),
      NewsItem(
        'Registro de ações para acompanhar o que foi criado, editado ou excluído no grupo.',
        _pessoal,
      ),
      NewsItem(
        'Proteção contra conflitos entre celulares na mesma pelada e tela para revisar partidas repetidas.',
        _pessoal,
      ),
      NewsItem(
        'Descarte de partida com erro agora limpa com segurança se ela tiver ficado pela metade.',
        _pessoal,
      ),
    ],
  ),
  // Identificada pela data (escolha do Enzo), sem número de versão.
  NewsRelease(
    title: 'Atualização de 31/12/2026',
    items: [
      NewsItem('Temas: 4 estilos e 3 cores, no claro ou no escuro.', _todos),
      NewsItem(
        'Toque no ícone de paleta, no topo, para escolher o tema.',
        _site,
      ),
      NewsItem(
        'Quem não é administrador também escolhe o tema, no ícone de paleta no '
        'topo.',
        _pessoal,
      ),
      NewsItem('Telas com o visual padronizado e mais fáceis de ler.', _todos),
      NewsItem(
        'Faltou gente para completar o time? Entra quem jogou menos entre os '
        'que acabaram de sair, e o aviso "Entra:" mostra antes de confirmar.',
        _apps,
      ),
      NewsItem('Jogador coringa ("café com leite"), com fila própria.', _apps),
      NewsItem('Troca de jogador em um toque, com opção de desfazer.', _apps),
      NewsItem(
        'As trocas aparecem nos lances, na súmula e no histórico.',
        _apps,
      ),
      NewsItem(
        'Acompanhe a "Fila de agora" na aba Peladas: quem está jogando e quem '
        'espera.',
        _online,
      ),
      NewsItem(
        'Peladas, elenco e estatísticas aparecem mais rápido quando o sinal '
        'está ruim.',
        _pessoal,
      ),
    ],
  ),
  NewsRelease(
    title: 'Versão 1.2.0',
    period: 'novembro e dezembro de 2026',
    items: [
      NewsItem(
        'Primeira versão do Peladex: funciona sem internet e sem conta, com os '
        'dados guardados no seu celular.',
        _peladex,
      ),
      NewsItem(
        'Organize a pelada: fila de chegada, sorteio dos times, placar, '
        'cronômetro, gols, assistências e goleiros.',
        _peladex,
      ),
      NewsItem('Backup: exporte e importe todos os seus dados.', _peladex),
      NewsItem(
        'Site para consultar ranking, peladas e jogadores pelo navegador, sem '
        'precisar entrar com conta.',
        _site,
      ),
      NewsItem(
        'Aba Início com os destaques do mês, a última pelada e as conquistas.',
        _todos,
      ),
      NewsItem(
        'Estatísticas de times e parcerias, melhor time da pelada, maiores '
        'duelos e troféus da resenha.',
        _todos,
      ),
      NewsItem(
        'Nota do jogador calculada pela história inteira, e ranking de '
        'goleiros próprio.',
        _todos,
      ),
      NewsItem('Formações no campo para cada tamanho de time.', _todos),
      NewsItem(
        'Histórico novo, com o resumo da pelada e cada partida em detalhes.',
        _todos,
      ),
      NewsItem('Dá para corrigir uma partida já encerrada.', _apps),
      NewsItem(
        'Fila equilibrada (opcional) e escolha do uniforme de cada time.',
        _apps,
      ),
      NewsItem(
        'Confirmação com digital, PIN ou senha antes de apagar ou editar dados '
        'importantes.',
        _apps,
      ),
      NewsItem(
        'Dados do grupo na nuvem, com login, administradores e pedidos de '
        'entrada.',
        _pessoal,
      ),
      NewsItem(
        'Sem internet, dá para criar pelada e jogadores e encerrar partidas: '
        'tudo é enviado quando o sinal voltar.',
        _pessoal,
      ),
      NewsItem('Avisos pessoais no sino, no topo da tela.', _pessoal),
      NewsItem(
        'O administrador compartilha o link do site do grupo.',
        _pessoal,
      ),
    ],
  ),
  NewsRelease(
    title: 'Versão 1.1.0',
    period: '1º de maio de 2026',
    items: [
      NewsItem('Entrada com e-mail e senha.', _pessoal),
      NewsItem('Temporadas, com ranking por temporada ou mês.', _pessoal),
      NewsItem(
        'Pódios, gráficos de evolução, comparação entre jogadores e medalhas.',
        _pessoal,
      ),
      NewsItem('Compartilhar o ranking como imagem.', _pessoal),
    ],
  ),
  NewsRelease(
    title: 'Versão 1.0.0',
    period: '27 de abril de 2026',
    items: [
      NewsItem('Primeira versão: grupos, peladas e elenco.', _pessoal),
      NewsItem(
        'Partida ao vivo com fila de chegada, sorteio, placar, cronômetro, gols '
        'e assistências.',
        _pessoal,
      ),
      NewsItem('Ranking e perfil de cada jogador.', _pessoal),
    ],
  ),
];
