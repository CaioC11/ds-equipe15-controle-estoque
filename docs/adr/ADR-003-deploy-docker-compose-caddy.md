# ADR-003 — Deploy com Docker Compose e Caddy (URL pública única)

- **Status:** Aceita
- **Data:** 30/11/2026
- **Equipe:** Equipe 15 — Controle de Estoque + Empréstimos (CIN0136)
- **Relacionada a:** Sprint 4 (Pitch e Apresentação do Deploy)

## Contexto

O sistema tem cinco peças que precisam subir juntas: front (React + Vite), back (NestJS + Prisma), banco da aplicação (PostgreSQL), Keycloak e o banco do Keycloak. Os boilerplates do CInCoders já trazem Dockerfiles para o back e para o front, mas o `docker-compose.yml` original serve apenas ao desenvolvimento (portas abertas, senhas padrão, código montado por volume). O projeto não tem CI/CD, e o enunciado da Sprint 4 não define onde nem como hospedar.

Restrições técnicas que pesaram na decisão:

- O front é servido sob o caminho `/controle-estoque-emprestimos` e recebe as URLs da API e do Keycloak em runtime, por substituição de placeholders no entrypoint do Nginx.
- O back exige que o `iss` do token seja exatamente `KEYCLOAK_AUTH_SERVER_URL/realms/Local`; portanto, navegador e back precisam enxergar o Keycloak pela mesma URL.
- Os termos de responsabilidade em PDF são gravados em disco e precisam sobreviver a reinícios.

## Decisão

1. **Orquestração com Docker Compose** (`deploy/docker-compose.yml`), com os serviços `caddy`, `front`, `back`, `postgres`, `keycloak`, `keycloak-db` e `realm-render`. O sistema sobe do zero com um comando.
2. **Caddy como único ponto de entrada**, roteando por caminho: `/auth` (Keycloak), `/controle-estoque-emprestimos/api` (back), `/api/docs` (Swagger) e `/controle-estoque-emprestimos` (front). Com um domínio real, o Caddy emite e renova o certificado HTTPS automaticamente.
3. **Configuração por variáveis de ambiente** (`deploy/.env`): `PUBLIC_HOST` e `PUBLIC_SCHEME` definem o endereço público; as demais URLs derivam dessas duas. O mesmo conjunto de arquivos serve para teste local e para uma VM com domínio.
4. **Migrations automáticas, seed manual.** O entrypoint do back executa `prisma migrate deploy` antes de iniciar a API. O seed de demonstração é executado manualmente, depois que o Keycloak estiver no ar, porque consulta a API administrativa dele.
5. **Persistência em volumes nomeados:** banco da aplicação, banco do Keycloak, termos em PDF e dados do Caddy.
6. **Hospedagem:** a entrega é o sistema reproduzível por um comando, demonstrado em ambiente local (`estoque.localhost`). Publicar em uma VM é opcional e não exige mudança de código: basta definir o domínio e `PUBLIC_SCHEME=https`.

## Alternativas consideradas

- **Serviços separados em plataformas PaaS** (Render, Railway etc.): rejeitada por dificultar o Keycloak (banco próprio e URL fixa) e o volume de PDFs.
- **Kubernetes:** excessivo para o tamanho e o prazo do projeto.
- **Sem proxy, com portas separadas:** exigiria CORS entre origens, HTTPS por serviço e URLs diferentes para navegador e back, o que quebra a validação do issuer.
- **CI/CD com registro de imagens:** fora do escopo da sprint; fica como evolução.

## Consequências

**Positivas:** ambiente reproduzível com um comando; HTTPS automático em produção; nenhuma alteração no código de autenticação do back; documentação em `deploy/README.md`.

**Negativas e dívidas conhecidas:**

- Não há CI/CD nem backup automático do banco.
- O CORS do back segue aberto (`enableCors()` sem restrição).
- O Caddy ocupa as portas 80 e 443 da máquina.
- O teste de ponta a ponta do ambiente publicado ainda não foi feito.