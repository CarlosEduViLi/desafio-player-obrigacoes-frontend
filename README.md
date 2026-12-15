# Gerenciamento de Obrigações — Frontend

Interface do desafio técnico do Grupo Player. Esta primeira etapa integra o Flutter Web à sessão da API e oferece a entrada, a restauração da sessão e a saída da conta.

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
- `lib/sessao/` contém as telas e o cliente de sessão. O cliente obtém o token CSRF da API antes do login e da saída. O navegador gerencia o cookie de sessão HTTP-only.
- `nginx.conf` serve os arquivos compilados e encaminha `/api` à API REST no Compose. A interface e suas requisições usam a mesma origem.
- `test/` cobre o contrato de sessão e a interface de login. `.github/workflows/ci.yml` automatiza análise, testes e build.

## Melhorias futuras

Implementar telas para empresas, responsáveis e obrigações, com edição, transições de status e anexos. Integrar também a gestão de acessos por empresa.

O planejamento está no [Trello público](https://trello.com/b/PpxMh07G/gerenciamento-de-obrigacoes-desafio-tecnico).
