---
name: validar-projeto
description: >-
  Use esta skill quando o usuário pedir para validar o projeto, checar se está tudo
  funcionando, rodar os testes e o analyze, ou verificar a saúde do App do Fut antes
  de um commit, merge ou release.
---

# Validar Saúde do Projeto (App do Fut)

Use este roteiro rápido para conferir se o projeto está íntegro e respeitando a arquitetura.

## Verificações
Execute na raiz do repositório:

1. **Isolamento do Supabase** (deve retornar saída vazia):
   ```bash
   grep -rl "supabase_flutter" lib | grep -v "^lib/data/supabase/" | grep -v "^lib/bootstrap_personal.dart"
   ```
2. **Análise estática do Flutter** (0 erros esperados):
   ```bash
   flutter analyze
   ```
3. **Testes automatizados** (todos devem passar):
   ```bash
   flutter test
   ```
4. **Conferência rápida do Git:**
   ```bash
   git status -sb
   ```
   Verifique se há alterações inesperadas em arquivos sensíveis (`pubspec.yaml`, `lib/utils/*_calculator.dart`, `supabase/`).

## Como reportar
Responda em **português simples** com um resumo objetivo:
- **Isolamento do Supabase:** OK ou listar arquivos fora do lugar.
- **Analyze:** quantidade de erros e warnings.
- **Testes:** quantos passaram e quantos falharam (se houver falha, explicar de forma simples o motivo).
- **Arquivos modificados:** destacar se há algo pendente ou sensível no `git status`.
