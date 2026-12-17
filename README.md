# Gerenciamento de Obrigações - Frontend

Interface do desafio técnico do Grupo Player. O Flutter Web oferece login, cadastro de empresas e responsáveis, gestão de contas e convites e consulta de obrigações.

## Tecnologias

Flutter Web 3.50.3 com Dart, componentes Material pelo pacote `material_ui`, cliente HTTP compartilhado e `package:web` para seleção e download de arquivos. Docker e Nginx entregam o build de produção; GitHub Actions executa análise estática, testes e compilação.

## Executar com Docker

Em uma pasta vazia, clone os dois repositórios lado a lado. Se você já tem as pastas `backend/` e `frontend/`, use seus clones existentes.

```powershell
git clone https://github.com/CarlosEduViLi/desafio-player-obrigacoes-backend.git backend
git clone https://github.com/CarlosEduViLi/desafio-player-obrigacoes-frontend.git frontend
```

Crie e preencha `backend/.env` a partir de `backend/.env.example` conforme o [README do backend](https://github.com/CarlosEduViLi/desafio-player-obrigacoes-backend#executar-localmente). Defina o login e a senha do administrador inicial no backend.

Na pasta pai, execute:

```powershell
docker compose --env-file backend/.env -f backend/compose.yaml -f frontend/compose.web.yaml up --build -d
```

Abra [http://localhost:8081](http://localhost:8081/) e use as credenciais da sua conta no backend. A API fica em [http://localhost:8080/api](http://localhost:8080/api) e sua [rota de saúde](http://localhost:8080/actuator/health) deve retornar `UP`. Mantenha o mesmo host ao testar uma sessão pelo navegador. A variável opcional `FRONTEND_PORT` altera a porta publicada. Se o administrador já existir no banco, a senha em uso é a cadastrada quando a conta foi criada.

Para facilitar a leitura, o comando de inicialização também pode ser dividido em linhas no PowerShell. O acento grave precisa ser o último caractere de cada linha continuada:

```powershell
docker compose `
    --env-file backend/.env `
    -f backend/compose.yaml `
    -f frontend/compose.web.yaml `
    up --build -d
```

Para consultar os serviços ou pará-los preservando os dados, use os mesmos parâmetros antes de `ps` ou `down`, respectivamente. As senhas reais permanecem no `backend/.env`, fora do Git.

## Interface e navegação

A navegação usa uma barra lateral em telas largas e abas em telas menores. As páginas compartilham cabeçalho, ações, cards, indicadores de situação e estados de carregamento, erro e lista vazia. As ações disponíveis acompanham o perfil autenticado.

Empresas, responsáveis e contas têm busca por texto. Obrigações também permitem filtrar por status, com contadores por situação. A busca local desconsidera diferenças de maiúsculas e acentos. Os cards separam os dados da obrigação das ações de anexos e status.

## Cadastro, perfis e convites

- O **administrador** cadastra e edita empresas e responsáveis. Em **Contas e acessos**, ele cria contas, ativa ou inativa funcionários e gestores, ajusta vínculos e gera convites.
- Na tela de login, use **Criar conta** e escolha **Responsável** ou **Gestor de empresa**. O cadastro já inicia uma sessão. As empresas aparecem após usar um convite válido ou receber um vínculo do administrador.
- O **responsável** consulta somente suas obrigações e envia/baixa anexos. O **gestor** gerencia as empresas liberadas, cria/edita responsáveis e obrigações, atribui pessoas e avança o status até a conclusão. Cada gestor pode ter várias empresas.
- O convite indica o perfil e a empresa, vale por 48 horas e só pode ser resgatado uma vez. Em **Usar convite**, cole o código entregue pelo escritório. Inativar uma conta invalida a sessão. Retirar um vínculo bloqueia o acesso aos dados da empresa.

Em **Responsáveis**, selecione as empresas da pessoa. A opção **Criar acesso para este responsável** permite definir login e senha no próprio cadastro ou na edição de uma pessoa que ainda não tem conta. Para contas antigas, o administrador usa **Contas e acessos → Vincular responsável**. Essa associação encerra sessões antigas e exige novo login. Contas sem responsável associado não recebem acesso por convite apenas. Cadastros compartilhados com empresas fora do escopo do gestor são alterados pelo administrador.

Senhas e nomes de empresas e responsáveis rejeitam emojis no cadastro e na edição, com validação no Flutter e no backend. A API também rejeita emojis nos nomes de arquivos anexados. Acentos, números e símbolos comuns são permitidos conforme as regras de cada campo. Títulos e descrições das obrigações aceitam emojis.

## Consulta de obrigações

Após entrar, abra a aba **Obrigações** para consultar título, descrição, empresa, responsável e status. Use **Atualizar obrigações** para buscar os dados novamente. A API limita os resultados às empresas autorizadas para a conta. Cadastros inativos continuam disponíveis no histórico.

Administradores e gestores usam **Nova obrigação** para cadastrar título, descrição opcional, empresa, responsável e data de vencimento. O status inicial é Pendente. O botão de edição de cada card abre os dados atuais. Novas atribuições oferecem cadastros ativos. Na edição, vínculos atuais com cadastros inativos continuam disponíveis para preservar o histórico. A seleção de responsáveis é filtrada pela empresa escolhida.

Nos cards, **Iniciar** avança de Pendente para Em andamento. **Concluir** pede confirmação e avança para Concluída. Cada operação é validada pela API. Uma obrigação concluída tem status definitivo. Durante o envio, o botão fica desabilitado para evitar solicitações duplicadas.

Os cards mostram o nome do responsável. O responsável não vê ações de criação, edição ou mudança de status; permanece disponível o envio de documentos nas obrigações atribuídas a ele. A API aplica as mesmas restrições em URLs diretas.

### Vencimento e ordem da lista

O formulário exige uma data ao criar a obrigação e aceita datas passadas, de hoje e futuras. A seleção começa vazia. Na edição, o campo apresenta a data existente; cancelar o calendário mantém a seleção anterior. Registros antigos sem prazo permitem salvar outros dados e receber uma data quando ela for conhecida. A versão atual não oferece remoção de um prazo já informado.

O cliente envia `dataVencimento` somente como `yyyy-MM-dd`, sem conversão UTC, e mostra `dd/MM/aaaa`. Respostas antigas com chave ausente ou `null` são apresentadas como **Sem vencimento**. Valores inválidos recebem tratamento de erro.

| Obrigação | Indicador adicional |
| --- | --- |
| Aberta, com data anterior ao dia atual | Vencida |
| Aberta, com vencimento no dia atual | Vence hoje |
| Aberta, com vencimento entre amanhã e o terceiro dia, inclusive | Vence em breve |
| Aberta, com vencimento posterior ao terceiro dia | Exibe a data, sem selo de urgência |
| Sem vencimento ou concluída | Sem selo de urgência |

Os indicadores usam texto e ícones, além das cores. “Vencida” não muda o status da obrigação. A referência é o calendário local do navegador; o uso em várias regiões exigirá definir explicitamente o fuso do escritório. O prazo é recalculado quando a tela é reconstruída, inclusive ao atualizar a lista.

Depois da busca e do filtro por status, a lista apresenta: abertas com data, da mais antiga para a mais recente; abertas sem data; concluídas. O desempate é por ID. A ordenação trabalha sobre uma cópia e os contadores continuam representando o status dos registros carregados para a conta.

Os testes fixam o dia de referência em 18/12/2026 para os limites de prazo. A conferência manual usa datas relativas ao dia da execução. Veja [QA de vencimento](docs/qa-vencimento.md).

## Documentos anexados

Use **Anexos** no card para listar documentos e baixá-los. Administradores, gestores e responsáveis autorizados podem selecionar vários arquivos e usar **Enviar arquivos**. O limite de tamanho é definido no backend. Se houver falha em um lote, os documentos já enviados aparecem na lista e os restantes permanecem na seleção para tentar novamente. Arquivos vazios ou com emojis no nome recebem orientação para correção.

O download mantém o nome original e passa pela verificação de acesso da API. A seleção e a gravação do arquivo usam os recursos do navegador, integrados por `package:web`.

## Desenvolvimento

O projeto usa Flutter Web 3.50.3 e Material. Para rodar com o SDK, suba primeiro a API com o Compose do backend. Dentro de `frontend/`, execute:

```powershell
flutter pub get --enforce-lockfile
flutter run -d web-server
```

O arquivo `web_dev_config.yaml` encaminha `/api` para a API local na porta 8080. Ajuste o destino caso a API use outra porta. Se o contêiner do frontend estiver ocupando a porta 8081, execute o servidor de desenvolvimento com `--web-port 8082`.

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub --no-web-resources-cdn
```

## Estrutura e decisões

- `lib/main.dart` restaura a sessão ao abrir a aplicação e alterna entre a tela de login e a tela autenticada.
- `lib/sessao/`, `lib/cadastros/` e `lib/acessos/` contêm as telas de sessão, cadastros e gestão de contas e convites.
- `lib/obrigacoes/` contém listagem, formulário de cadastro e edição e ações de status. Seus widgets específicos ficam em `lib/obrigacoes/widgets/`.
- `lib/obrigacoes/prazo_obrigacao.dart` concentra classificação de prazo, formatação e ordenação. O indicador visual de urgência fica em `lib/obrigacoes/widgets/indicador_prazo_obrigacao.dart`, separado do status de negócio.
- `lib/anexos/` reúne listagem, envio, download e integração com o seletor de arquivos do navegador.
- `lib/widgets/` reúne componentes compartilhados entre funcionalidades, incluindo `PaginaLista`, `CampoBusca`, `CardRegistro`, `SeloRegistro`, `EstadoVazio` e `MensagemErro`. Cadastros e obrigações utilizam o mesmo card e a mesma estrutura de página.
- `lib/validacao/` centraliza a identificação de emojis e a validação de senhas usada nos dois formulários de criação de conta.
- `lib/api/` centraliza as chamadas à API e obtém o token CSRF antes das operações de gravação. O navegador gerencia o cookie de sessão HTTP-only.
- `nginx.conf` serve os arquivos compilados e encaminha `/api` à API REST no Compose. A interface e suas requisições usam a mesma origem. Os arquivos estáticos são revalidados pelo navegador a cada uso para carregar as atualizações da interface.
- `test/` cobre sessão, cadastros, convites, gestão de acessos, obrigações e anexos, incluindo falhas parciais no envio e recuperação do conteúdo baixado. `.github/workflows/ci.yml` automatiza análise, testes e build.

Os 30 testes atuais incluem criação de responsável com login pelo gestor, filtros de obrigações, ações permitidas por perfil e envio de anexos pelo responsável sem habilitar ações de gestão. A cobertura de vencimento verifica a leitura de respostas antigas, datas inválidas, envio sem hora/fuso, limites de urgência, ordenação, calendário, cancelamento e edição de registro legado. A autorização definitiva é aplicada pela API, inclusive em chamadas diretas às URLs.

## Melhorias futuras

Adicionar paginação e filtros na API para grandes listas, indicadores de progresso para transferências de arquivos e testes de navegador automatizados contra a API. A busca e os filtros atuais trabalham sobre os dados já carregados na interface.

O planejamento está no [Trello público](https://trello.com/b/PpxMh07G/gerenciamento-de-obrigacoes-desafio-tecnico).
