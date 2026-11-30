# Deploy — Controle de Estoque + Empréstimos (Equipe 15)

Tudo sobe com Docker Compose, atrás de um único endereço público.

## Arquitetura

| Serviço | Papel | Caminho público |
|---|---|---|
| `caddy` | Porta de entrada, HTTPS automático e roteamento | `/` |
| `front` | React + Vite servido por Nginx | `/controle-estoque-emprestimos` |
| `back` | API NestJS + Prisma (aplica as migrations ao iniciar) | `/controle-estoque-emprestimos/api/v1` |
| `keycloak` + `keycloak-db` | Login (OIDC) e seu banco | `/auth` |
| `postgres` | Banco da aplicação | interno |

Os termos em PDF ficam no volume `termos`.

## Teste local (PowerShell)

```powershell
cd deploy
Copy-Item .env.example .env        # troque as senhas se quiser
docker compose up -d --build
docker compose logs -f keycloak    # espere o Keycloak terminar de subir (Ctrl+C para sair)
docker compose exec back npx prisma db seed
```

Acesse http://estoque.localhost/controle-estoque-emprestimos/

Usuários de demonstração (definidos em `realm.prod.json`):

| Usuário | Senha | Perfil |
|---|---|---|
| `admin` | `AdminDemo2026` | ADMIN |
| `user` | `UserDemo2026` | USER (gestor do estoque criado pelo seed) |

Console do Keycloak: http://estoque.localhost/auth (usuário `admin`, senha `KEYCLOAK_ADMIN_PASSWORD` do `.env`).
Swagger: http://estoque.localhost/api/docs

## Em uma VM com domínio

1. Instale Docker na VM e libere as portas 80 e 443.
2. Aponte um domínio (ou subdomínio) para o IP da VM.
3. No `.env`: `PUBLIC_HOST=seu-dominio.com` e `PUBLIC_SCHEME=https`.
4. `docker compose up -d --build` e depois o seed (comando acima).

## Observações

- O navegador só permite o login (PKCE) em HTTPS ou em `localhost`; por isso o teste local usa `estoque.localhost`.
- O realm só é importado na primeira subida. Se mudar `PUBLIC_HOST` depois, recrie os volumes (apaga os dados): `docker compose down -v`.
- As senhas do realm são de demonstração: troque antes de qualquer uso real.
- Parar: `docker compose down` (mantém os dados). Logs: `docker compose logs -f back`.
