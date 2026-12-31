# Avaliação de Design — Lote 4 (Configurações, Backup, Admin, Entrada, Compartilhar e Site)

- **Método:** Impeccable Critique — Avaliação A (plataforma nativa `android`, referência `390×844dp` @ 2x, dados fictícios em `docs/design/telas/antes/`).
- **Escopo:** Configurações (`SettingsScreen`), Backup (`BackupScreen`), Administração (`ManageMembersScreen`, `ManageSeasonsScreen`, `ManageJoinRequestsScreen`, `ManageBadgesScreen`, `ManageFormationsScreen`), Entrar no Grupo (`JoinGroupScreen`), Compartilhar (`ShareLinkScreen`) e Site (`GroupDashboardScreen` em modo `webReadonly`).
- **Fora do escopo:** `DraftScreen` e `AdminDebugScreen` (conforme regra da Onda 1B).

---

## 1. Configurações (`SettingsScreen`)
**Imagem:** `docs/design/telas/antes/lote4_01_configuracoes.png`
**Nota:** **24 / 40** *(Aceitável — organização das seções precisa ser agrupada)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 2 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 2 |
| 7. Flexibilidade e eficiência | 2 |
| 8. Estética e minimalismo | 2 |
| 9. Recuperação de erros | 2 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T4-01] [P1] Sete itens misturados sob "CUSTOMIZAÇÕES & GESTÃO" no topo da tela** — *Tamanho: média*
   - **Problema:** Opções de uso frequente do jogo (`Formações Táticas Padrão`), gestão do grupo (`Membros`, `Temporadas`, `Solicitações`, `Link do site`), cosméticos e ferramenta técnica (`Admin & Debug Cache`) aparecem juntos no mesmo bloco gigante, empurrando `Aparência` e `Regras da partida` para longe da primeira dobra.
   - **Proposta:** Reorganizar em 4 grupos claros (`Partida`, `Aparência`, `Grupo`, `Segurança e dados`) — **coberto pelas propostas C1, C2 e C5 de `docs/ONDAS_SWARM.md`**.
2. **[T4-02] [P2] "Admin & Debug Cache" em destaque na 2ª posição da tela** — *Tamanho: pequena*
   - **Problema:** Uma ferramenta de diagnóstico técnico aparece antes de `Gerenciar Membros` e `Gerenciar Temporadas`, usando jargão técnico ("Debug Cache").
   - **Proposta:** Mover para o final do grupo `Segurança e dados` (junto com C1), mantendo o fluxo técnico intacto.
3. **[T4-03] [P2] Campo numérico de "Máximo de coringas por time" exige digitação em vez de `−` e `+`** — *Tamanho: pequena*
   - **Problema:** Enquanto o sheet da partida já usa `− 1 +`, a configuração/formulário exige abrir o teclado para digitar um número simples.
   - **Proposta:** Substituir por controle `−` e `+` — **coberto pelas propostas C3, C4 e C6**.

### O que deve ficar
- Botão `?` de ajuda no canto superior direito.
- Cartões claros com ícone colorido em caixa, título, descrição curta e seta `›`.
- Seção de Aparência com troca ao vivo de Estilo, Cor e Modo.

---

## 2. Backup do Banco (.db) (`BackupScreen` — Peladex)
**Imagem:** `docs/design/telas/antes/lote4_02_backup.png`
**Nota:** **33 / 40** *(Bom — claro, direto e bem explicado)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 4 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 4 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 3 |

### Problemas (máx. 5)
1. **[T4-04] [P2] "Importar banco (.db)" tem o mesmo destaque verde primário de "Exportar"** — *Tamanho: pequena*
   - **Problema:** Importar substitui todos os dados atuais do aparelho, mas o botão tem exatamente o mesmo peso visual de Exportar (que é uma ação segura de leitura).
   - **Proposta:** Manter `Exportar banco (.db)` como botão preenchido primário e usar `OutlinedButton` (ou contorno `tokens.warning`) em `Importar banco (.db)` para sinalizar cautela antes do toque.

### O que deve ficar
- Banner amarelo no topo avisando para fazer backup apenas entre partidas.
- Textos simples explicando que um backup automático de segurança é salvo antes de importar.

---

## 3. Administração — Membros, Temporadas, Pedidos, Insígnias e Formações
**Imagens:** `lote4_03_admin_membros.png` a `lote4_07_admin_formacoes.png`
**Nota média do conjunto:** **30 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 3 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 3 |

### Problemas (máx. 5)
1. **[T4-05] [P2] `ManageBadgesScreen` usa amarelo fixo na aba ativa e no botão principal** — *Tamanho: pequena*
   - **Problema:** Em `Customizações` (`lote4_06_admin_insignias.png`), o indicador da aba `"Troféus"` e o botão `"+ Criar Primeiro Troféu"` usam amarelo hardcoded em vez de `tokens.accent`, quebrando a identidade da cor escolhida pelo usuário (Azul/Verde/Vermelho).
   - **Proposta:** Usar `tokens.accent` e `tokens.onAccent` no indicador de aba e no CTA principal.
2. **[T4-06] [P2] `ManageJoinRequestsScreen` deixa linha em branco se o nome do pedido vier nulo/vazio** — *Tamanho: pequena*
   - **Problema:** Em `lote4_05_admin_pedidos.png`, quando o campo esperado no mapa não está preenchido, o cartão exibe o avatar e os botões `✓`/`✕` sem nenhum texto visível.
   - **Proposta:** Garantir fallback textual explícito (`"Jogador sem nome"`) quando o campo vier vazio ou nulo.
3. **[T4-07] [P2] `ManageSeasonsScreen` tem lápis e lixeira muito próximos no cartão** — *Tamanho: pequena*
   - **Problema:** Em `lote4_04_admin_temporadas.png`, o ícone de editar e o de excluir temporada ficam lado a lado com pouco espaçamento, facilitando toque errado na lixeira.
   - **Proposta:** Aumentar o espaçamento entre editar e excluir ou agrupar em menu `⋮`.
4. **[T4-08] [P3] `ManageFormationsScreen` usa plural fixo para 1 jogador ("1 defensores, 1 meias, 1 atacantes")** — *Tamanho: pequena*
   - **Problema:** Em `lote4_07_admin_formacoes.png`, as descrições das formações `1-2-1`, `1-1-2` e `3-1` mostram `"1 defensores"` e `"1 atacantes"`.
   - **Proposta:** Ajustar singular/plural (`1 defensor`, `1 meia`, `1 atacante`).
5. **[T4-09] [P3] `ManageMembersScreen` sem campo de busca** — *Tamanho: pequena*
   - **Problema:** Em grupos reais com dezenas de jogadores (ex.: 71 no Fut do INF), encontrar um membro para promover/rebaixar exige rolar toda a lista.
   - **Proposta:** Adicionar barra de busca compacta no topo quando houver mais de 8 membros.

### O que deve ficar
- `ManageFormationsScreen`: excelente miniatura visual do campinho verde com bolinhas de posição e selo `PADRÃO`.
- `ManageMembersScreen`: indicação clara `(você)` e switch nítido com bolinha branca sobre azul.
- `ManageSeasonsScreen`: tag verde `Atual` super legível.

---

## 4. Entrar em um Grupo (`JoinGroupScreen`)
**Imagem:** `docs/design/telas/antes/lote4_08_entrar_grupo.png`
**Nota:** **32 / 40** *(Bom — direto ao ponto)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 4 |
| 5. Prevenção de erros | 3 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 4 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T4-10] [P3] Campo "Código de convite" sem exemplo de formato nem botão "Colar"** — *Tamanho: pequena*
   - **Problema:** O usuário recebe o código pelo WhatsApp e precisa segurar dentro do campo para colar; um ícone `Colar` no final do campo agiliza o fluxo no celular.
   - **Proposta:** Adicionar `suffixIcon` de colar da área de transferência e `hintText` curto (ex.: `"Ex.: FUT2026"`).

### O que deve ficar
- Fluxo limpo com apenas 2 campos, nome pré-preenchido e botão primário largo `SOLICITAR ENTRADA`.

---

## 5. Compartilhar / Link do Site (`ShareLinkScreen`)
**Imagem:** `docs/design/telas/antes/lote4_09_compartilhar.png`
**Nota:** **33 / 40** *(Bom)*

- **Nota técnica sobre a captura:** A caixa da URL usa fonte `monospace` do sistema operacional, que no ambiente Linux headless de teste apareceu como blocos brancos; no Android real exibe a URL normalmente.

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 4 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 4 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 4 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T4-11] [P3] Ação "Girar link" usa termo pouco intuitivo para não técnicos** — *Tamanho: pequena*
   - **Problema:** `"Girar link"` é jargão técnico (*rotate token*); um organizador pode ficar em dúvida se isso apaga o site ou só gera um endereço novo.
   - **Proposta:** Trocar o rótulo para `"Gerar novo link"` (com subtítulo de confirmação explicando que o anterior deixa de funcionar).

### O que deve ficar
- Hierarquia impecável dos 3 botões: `Copiar` (primário cheio), `Girar link` (secundário azul contorno) e `Desativar link` (destrutivo vermelho contorno).

---

## 6. Site Somente Leitura (`GroupDashboardScreen` em modo `webReadonly`)
**Imagem:** `docs/design/telas/antes/lote4_10_site_web.png`
**Nota:** **31 / 40** *(Bom)*

| Heurística | Nota |
|---|---|
| 1. Visibilidade do estado | 3 |
| 2. Linguagem do usuário | 4 |
| 3. Controle e liberdade | 3 |
| 4. Consistência e padrões | 3 |
| 5. Prevenção de erros | 4 |
| 6. Reconhecimento vs. memória | 3 |
| 7. Flexibilidade e eficiência | 3 |
| 8. Estética e minimalismo | 3 |
| 9. Recuperação de erros | 3 |
| 10. Ajuda contextual | 2 |

### Problemas (máx. 5)
1. **[T4-12] [P2] Herda barra inferior sem rótulo nas abas inativas (`COM-01`)** — *Tamanho: pequena*
   - **Problema:** Visitantes que abrem o site no iPhone pela primeira vez veem 3 ícones sem texto na barra inferior (calendário, bonecos, barras).
   - **Proposta:** Aplicar `COM-01` (exibir sempre os 4 rótulos: `Início`, `Peladas`, `Jogadores`, `Estatísticas`).
2. **[T4-13] [P3] Herda "(0 ativos na temporada)" no cartão Jogadores** — *Tamanho: pequena*
   - **Problema:** Mesmo texto de `T1-02` visível para visitantes do site.
   - **Proposta:** Aplicar a mesma correção de texto de `T1-02`.

### O que deve ficar
- Remoção limpa dos botões de admin (engrenagem, sino, perfil) no modo somente leitura.
- Tema fixo escuro legível e mesma estrutura do app.
