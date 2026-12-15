# Gerenciamento de Obrigações - Frontend

Interface do desafio técnico do Grupo Player. O Flutter Web oferece login, cadastro de empresas e responsáveis, gestão de contas e convites e consulta de obrigações.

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

Abra [http://127.0.0.1:8081](http://127.0.0.1:8081/) e use as credenciais da sua conta no backend. A variável opcional `FRONTEND_PORT` altera a porta publicada. Se o administrador já existir no banco, a senha em uso é a cadastrada quando a conta foi criada.

## Cadastro, perfis e convites

- O **administrador** cadastra e edita empresas e responsáveis. Em **Contas e acessos**, ele cria contas, ativa ou inativa funcionários e gestores, ajusta vínculos e gera convites.
- Na tela de login, use **Criar conta** e escolha **Funcionário** ou **Gestor de empresa**. O cadastro já inicia uma sessão. As empresas aparecem após usar um convite válido ou receber um vínculo do administrador.
- O **funcionário** trabalha nas obrigações das empresas liberadas e pode consultar os responsáveis quando tem vínculo. O **gestor** consulta os dados da empresa liberada.
- O convite indica o perfil e a empresa, vale por 48 horas e só pode ser resgatado uma vez. Em **Usar convite**, cole o código entregue pelo escritório. Inativar uma conta invalida a sessão. Retirar um vínculo bloqueia o acesso aos dados da empresa.

O responsável é o cadastro usado no vínculo com uma obrigação. As contas que entram no sistema são gerenciadas pelo fluxo de acesso.

Senhas e nomes de empresas e responsáveis rejeitam emojis no cadastro e na edição, com validação no Flutter e no backend. A API também rejeita emojis nos nomes de arquivos anexados. Acentos, números e símbolos comuns são permitidos conforme as regras de cada campo. Títulos e descrições das obrigações aceitam emojis.

## Consulta de obrigações

Após entrar, abra a aba **Obrigações** para consultar título, descrição, empresa, responsável e status. Use **Atualizar obrigações** para buscar os dados novamente. A API limita os resultados às empresas autorizadas para a conta. Cadastros inativos continuam disponíveis no histórico.

Administradores e funcionários usam **Nova obrigação** para cadastrar título, descrição opcional, empresa e responsável. O status inicial é Pendente. O botão de edição de cada card abre os dados atuais. Novas atribuições oferecem cadastros ativos. Na edição, vínculos atuais com cadastros inativos continuam disponíveis para preservar o histórico. O gestor consulta os cards.

Nos cards, **Iniciar** avança de Pendente para Em andamento. **Concluir** pede confirmação e avança para Concluída. Cada operação é validada pela API. Uma obrigação concluída tem status definitivo. Durante o envio, o botão fica desabilitado para evitar solicitações duplicadas.

O gestor consulta as obrigações da empresa liberada. Como esse perfil possui acesso restrito ao cadastro de responsáveis, o card identifica o responsável pelo ID. Para administrador e funcionário com vínculo, o nome é carregado pelo cadastro de responsáveis.

## Documentos anexados

Use **Anexos** no card para listar documentos e baixá-los. Administradores e funcionários também podem selecionar vários arquivos e usar **Enviar arquivos**. O limite de tamanho é definido no backend. Se houver falha em um lote, os documentos já enviados aparecem na lista e os restantes permanecem na seleção para tentar novamente. Arquivos vazios ou com emojis no nome recebem orientação para correção.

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
- `lib/anexos/` reúne listagem, envio, download e integração com o seletor de arquivos do navegador.
- `lib/widgets/` reúne componentes compartilhados entre funcionalidades, incluindo `CardRegistro`, `EstadoVazio` e `MensagemErro`. Cadastros e obrigações utilizam o mesmo card.
- `lib/validacao/` centraliza a identificação de emojis e a validação de senhas usada nos dois formulários de criação de conta.
- `lib/api/` centraliza as chamadas à API e obtém o token CSRF antes das operações de gravação. O navegador gerencia o cookie de sessão HTTP-only.
- `nginx.conf` serve os arquivos compilados e encaminha `/api` à API REST no Compose. A interface e suas requisições usam a mesma origem. Os arquivos estáticos são revalidados pelo navegador a cada uso para carregar as atualizações da interface.
- `test/` cobre sessão, cadastros, convites, gestão de acessos, obrigações e anexos, incluindo falhas parciais no envio e recuperação do conteúdo baixado. `.github/workflows/ci.yml` automatiza análise, testes e build.

## Melhorias futuras

Adicionar filtros e paginação para grandes listas de obrigações e indicadores de progresso para transferências de arquivos.

O planejamento está no [Trello público](https://trello.com/b/PpxMh07G/gerenciamento-de-obrigacoes-desafio-tecnico).
