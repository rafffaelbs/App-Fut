# Requisitos de design: SH1 temas e SH2 padronização

Salvar como docs/REQUISITOS_DESIGN.md. Só começa com o Bloco 1 na main e testado.
Não alterar fórmulas, banco (tabelas, colunas, RLS, RPCs), chaves salvas existentes, nem adicionar pacotes. Só lib/data/supabase/ e lib/bootstrap_personal.dart importam supabase_flutter.

## O que o Impeccable pode mudar
- Pode: tipografia, escala de tamanhos, espaçamentos, cantos, bordas, sombras, degradês, tons neutros e os tons exatos de azul, verde e vermelho, para cada estilo ficar com cara própria e menos genérico.
- Não pode: a lista dos quatro estilos, as três cores, claro e escuro, cores com significado fixas, textos, cálculos, ordem das informações, o que cada tela faz.
- Os arquivos HTML em docs/design/ são o ponto de partida, não o desenho final. O Enzo aprova a versão refinada antes de ir para o Flutter.

Branches: feat/sh1-temas e depois feat/sh2-padrao, cada uma com um único commit no final. Os workers podem fazer commits parciais nas suas cópias; o coordenador os junta.

## SH1 - Temas

ESTILO (decidido: tema não é só cor)
- Três escolhas separadas em Configurações: ESTILO, COR e MODO claro/escuro.
- O estilo muda cantos, degradês, sombras, bordas e fontes; a estrutura das telas é a mesma em todos.
- Entram os quatro (decidido pelo Enzo):
  - A "Súmula": limpo, padrão, Inter + Oswald, cantos 12. docs/design/Main.dc.html
  - B "Estádio": degradê no cabeçalho e botões, cantos 2-4, Barlow Condensed itálico maiúsculo. docs/design/Estadio.dc.html
  - C "Suave": cantos 16-22, degradê leve, sombras, Plus Jakarta Sans. docs/design/Suave.dc.html
  - D "Várzea": cartaz, bordas de 2, sombra dura, fundo creme, Archivo Black + Space Grotesk. docs/design/Varzea.dc.html
- Visão geral pronta: docs/design/estilos.html e estilos.png. Os arquivos .dc.html guardam as cores de cada estilo, modo e cor.
- Fontes novas entram como arquivos em assets, com a licença, sem pacote novo e sem baixar da internet. As fontes podem mudar no refinamento.

COMO É HOJE
- Há dois temas escuros (lib/theme/app_theme.dart e neutral_theme.dart), mas as telas usam cores escritas direto no código (lib/constants/app_colors.dart e muitos Colors.white, Colors.white54 etc.). Por isso o Peladex, que tem tema verde, ainda mostra azul em várias telas, e um tema claro hoje deixaria texto branco em fundo branco.

COMO DEVE FICAR (decidido pelo Enzo)
1. Em Configurações, duas escolhas separadas: MODO claro ou escuro, e COR azul, verde ou vermelho (6 combinações, vezes os estilos). Outras cores podem vir depois: deixar fácil de acrescentar.
2. Vale nos dois apps. Padrão: pessoal em azul escuro, Peladex em verde escuro. [SUPOSIÇÃO]
3. A troca vale na hora e é lembrada (chaves locais NOVAS). O site continua em azul escuro. [SUPOSIÇÃO]
4. Mudam com o tema: fundo, superfícies, bordas, textos, cor dos botões e destaques.
5. Cores com significado ficam FIXAS em qualquer tema (decidido): times e uniformes, pílula de nota, cartas (bronze a lendária) e cosméticos, cartões amarelo e vermelho, verde de sucesso e vermelho de erro, gramado e gráficos. No modo claro, garantir leitura (ex.: contorno no time Branco).
6. O tema vermelho usa um tom que não se confunda com o vermelho de erro e de cartão. [SUPOSIÇÃO]
7. Telas passam a ler as cores do tema (ThemeExtension), sem pacote novo. Nenhuma tela fica com cor de fundo, texto ou borda escrita direto no código.

DIVISÃO
- @base (sozinho, primeiro): estilos, cores, modos, a escolha em Configurações e os testes.
- Depois, em paralelo, migrar as telas, cada arquivo com um só dono: @w1 match_screen.dart, screens/match/ e widgets/match/; @w2 ranking, estatísticas, histórico e player_detail com seus widgets; @w3 todo o resto.

TESTES: cada estilo, cor e modo em cada app; fechar e abrir mantém; nenhum texto ilegível no claro; nenhuma tela do Peladex com azul no tema verde; flutter analyze e flutter test.

## SH2 - Padronização das telas
Começa só depois da SH1 juntada.

COMO É HOJE (exemplos achados nas telas de estatística; o Enzo citou essas telas)
- season_stats_screen.dart tem uma paleta própria (classe _Vs, com borda azul que não existe no resto do app) e título dentro da tela.
- Ranking usa outros cinzas e caixas "Ordenar por" diferentes; o filtro de período muda entre estatísticas e carta do jogador (player_detail.dart).
- Seletores diferentes para a mesma função: botões desenhados à mão em season_stats e ChoiceChip em team_stats_view.
- Cantos arredondados de 4 a 20 e muitos tamanhos de texto (10 a 26) sem padrão.

COMO DEVE FICAR
1. Começar pelas telas de estatística (estatísticas, estatísticas de times, ranking, carta do jogador, comparação) e usá-las como modelo para as demais.
2. Um só componente para cada coisa: cabeçalho, cartão, seletor de abas, filtro de período, caixa "Ordenar por", linha de jogador, pódio, botões, janelas de confirmação.
3. Uma só escala de cantos, espaçamentos e tamanhos de texto.
4. Mesmo visual para "carregando", "vazio" e "erro com Tentar de novo".
5. Componentes em lib/widgets/shared/. Não mudar o que cada tela faz, nem cálculos, textos ou ordem das informações.

DIVISÃO
- @base (sozinho, primeiro): inventário das diferenças (todas as telas) e os componentes compartilhados.
- Depois @w1, @w2 e @w3 com os mesmos donos de arquivo da SH1. @w2 começa.

TESTES: os testes existentes continuam passando; conferir cada tela nos dois apps, no claro e no escuro; listar no resumo final as telas alteradas.
