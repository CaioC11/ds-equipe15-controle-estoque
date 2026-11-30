# ADR-004 — Keycloak no deploy: issuer único, realm de produção e modo de execução

- **Status:** Aceita
- **Data:** 30/11/2026
- **Equipe:** Equipe 15 — Controle de Estoque + Empréstimos (CIN0136)
- **Relacionada a:** ADR-003

## Contexto

A autenticação usa Keycloak (OIDC). Pontos do código que condicionam o deploy:

- O back valida o token com a biblioteca `jose`, exigindo `iss` igual a `KEYCLOAK_AUTH_SERVER_URL/realms/Local`, e busca as chaves (JWKS) nessa mesma URL.
- O token precisa trazer o client `controle-estoque-emprestimos-back` em `aud` ou `azp`.
- O papel (ADMIN ou USER) vem das roles de realm; usuário sem nenhuma delas recebe 403.
- Os gestores de cada estoque são gravados pelo `sub` (id do usuário no Keycloak).
- O login do front usa PKCE, que só funciona em HTTPS ou em `localhost`.

O `realm.json` do boilerplate é só de desenvolvimento: URLs `localhost`, senhas `admin/admin`, secret `dev-secret` e ids de usuário aleatórios a cada importação.

## Decisão

1. **Manter o Keycloak 18 do boilerplate** em modo `start-dev`, com PostgreSQL próprio, atrás do Caddy (`KC_PROXY=edge`, `KC_HOSTNAME` = domínio público). Mantém compatibilidade com o realm e com o seed existentes.
2. **Uma única URL para o Keycloak.** O back usa a mesma URL pública do navegador. Dentro da rede do Docker, o Caddy recebe o nome público como alias, de modo que o back chega ao Keycloak pelo mesmo endereço e o `iss` coincide.
3. **Realm de produção** em `deploy/realm.prod.json`:
   - URLs com o marcador `__PUBLIC_URL__`, substituído na subida pelo serviço `realm-render`;
   - ids dos usuários fixos, para que os gestores guardados no banco não fiquem órfãos se o Keycloak for recriado;
   - role `sys_controle-estoque-emprestimos-users` incluída na role padrão, para que todo usuário novo entre com acesso básico;
   - senhas e secret diferentes dos de desenvolvimento;
   - `sslRequired: none`, pois o TLS é terminado no Caddy.
4. **Importação única.** O realm só é importado na primeira subida; trocar o domínio depois exige recriar os volumes (`docker compose down -v`).
5. **Teste local em `estoque.localhost`**, que o navegador trata como contexto seguro, permitindo o PKCE sem certificado.

## Alternativas consideradas

- **Alterar o código do back para separar a URL do issuer da URL do JWKS:** resolveria o acesso interno, mas mexe em código de autenticação já testado e fora do escopo da sprint.
- **Executar o Keycloak em modo de produção (`start`):** exige build otimizado, configuração de hostname e TLS próprios e aumenta o risco para o prazo.
- **Atualizar a versão do Keycloak:** pode alterar o formato do realm e do caminho `/auth`, afetando o seed e o front.

## Consequências

**Positivas:** login funcional com a mesma configuração em ambiente local e em VM; gestores preservados entre recriações do Keycloak; nenhuma alteração no código do back.

**Negativas e dívidas conhecidas:**

- O modo `start-dev` não é indicado para produção real.
- As senhas dos usuários de demonstração ficam no repositório e precisam ser trocadas antes de qualquer uso real.
- O Keycloak 18 é antigo e deve ser atualizado em uma evolução futura.
- Mudar o domínio depois da primeira subida exige apagar os dados do Keycloak.