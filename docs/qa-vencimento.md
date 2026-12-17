# QA da interface com vencimento

Base estável: `9f6f54e`. A branch `feat/vencimento-obrigacoes` acompanha a alteração de contrato da API do backend, que passa a exigir prazo no cadastro. O [PR do backend](https://github.com/CarlosEduViLi/desafio-player-obrigacoes-backend/pull/1) contém migration, regras, testes e relato da atualização V9 → V10.

## Resultado automatizado

`flutter analyze --no-pub` terminou sem apontamentos; `flutter test --no-pub` passou com **30 testes** e o build web de produção foi gerado com sucesso.

| Caso | Evidência |
| --- | --- |
| UI-01 — compatibilidade | Modelo aceita chave de vencimento ausente ou nula e interpreta ISO sem deslocamento de dia. Valor inválido gera erro, em vez de virar ausência. |
| UI-02 — urgência | Relógio fixo em 18/12/2026: 16/12 vencida, 18/12 hoje, 19/12 e 21/12 em breve, 22/12 sem urgência e concluída sem selo. Inclui viradas de mês/ano e ano bissexto. |
| UI-03 — ordenação e filtros | Abertas com data, abertas sem data e concluídas, com desempate por ID e sem modificar a lista original. Busca e filtro preservam o significado dos contadores por status. |
| UI-04 — formulário | Cadastro sem seleção falha; seleção envia somente `yyyy-MM-dd`; edição exibe o prazo salvo; cancelar mantém a data; nova data é salva; legado permite editar sem data. |
| REG-01 — status | Testes existentes mantêm avanço, confirmação de conclusão, conflitos e bloqueio de duplo envio. |
| ACL-01 — interface por perfil | Gestor mantém gestão; responsável tem leitura/anexos sem ações de criar, editar ou alterar status. A autorização definitiva continua na API. |
| ANX-01 — arquivos | Fluxos existentes de seleção, upload multipart, falha parcial e download preservados. |

Os testes de domínio estão em `test/prazo_obrigacao_test.dart`; a integração dos cartões, filtros e legado está em `test/vencimento_widgets_test.dart`. O fluxo do calendário e a persistência do formulário são cobertos também por `test/obrigacoes_edicao_test.dart`.

## Conferência manual em 17/12/2026

O ambiente `player-qa` utiliza banco e arquivos próprios, API na porta 18080 e frontend em `http://localhost:18081`. Foram usados somente nomes e documentos fictícios de farma, cadastrados pela API e pela interface do produto. Não há seed de aplicação com credenciais.

- Gestor consultou as obrigações da Farmácia Vida Nova e encontrou vencida, vence hoje, vence em breve, prazo futuro e registro sem prazo. A ordem priorizou as abertas com data.
- No formulário de criação, o vencimento começou vazio e apresentou mensagem de obrigatoriedade ao salvar sem seleção.
- O calendário abriu em português. Selecionar outra data e cancelar manteve o valor anterior. Confirmar, salvar e reabrir exibiu a data nova. A data do cenário “vence hoje” foi restaurada após esse teste.
- A obrigação “Conferir recibo da apresentação (QA)” foi criada pela interface com vencimento explícito e status Pendente, iniciada e concluída. A data permaneceu visível e o selo de urgência deixou de aparecer após a conclusão.
- Um registro anterior sem prazo foi editado e salvo sem exigir ou presumir vencimento.
- Tela e calendário foram conferidos em largura de 390 pixels; ações, datas e selos permaneceram legíveis.
- Responsável viu apenas suas obrigações, com prazo e anexos, sem ações de gestão. Enviou dois documentos pelo seletor do navegador e baixou um deles; o SHA-256 foi idêntico ao original.
- Após recarregar o navegador, a sessão e os registros continuaram acessíveis. Não foram registrados erros de console na última conferência.

As datas manuais são relativas ao dia do ensaio; o relógio do computador não foi alterado. Os testes automatizados usam a referência fixa de 18/12/2026.

## Capturas para demonstração offline

As imagens contêm apenas dados fictícios e não incluem senhas nem tokens.

### Lista no desktop

![Lista com vencimentos](imagens/vencimentos-desktop.jpg)

### Lista em tela estreita

![Vencimentos em tela estreita](imagens/vencimentos-mobile.jpg)

### Anexos pelo responsável

![Documentos enviados pelo responsável](imagens/anexos-responsavel.jpg)

## Como repetir

1. Use o par de branches `feat/vencimento-obrigacoes` dos dois repositórios e configure um `.env` de testes.
2. Prepare um ambiente Compose isolado, ajustando o nome fixo da API e as portas em override local se houver outra instalação. Nome de projeto sozinho não elimina essas colisões.
3. Cadastre empresas/responsáveis ativos e associe as contas corretamente. Prepare datas relativas ao dia local, incluindo passado, hoje, terceiro dia e futuro.
4. Execute `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub`, `flutter test --no-pub` e `flutter build web --release --no-pub --no-web-resources-cdn`.
5. Repita a criação, edição, cancelamento, busca, filtro, mudança de status e anexos pelos perfis adequados. Confira o pipeline do commit exato no PR.

O prazo usa o calendário local do navegador. Definir fuso fixo do escritório para uso em várias regiões, recorrência e alertas são evoluções posteriores.
