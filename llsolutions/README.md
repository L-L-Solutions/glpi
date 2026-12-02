# Customizacoes L&L Solutions — GLPI (`L-L-Solutions/glpi`)

Este diretorio centraliza todas as customizacoes da L&L Solutions sobre o fork do GLPI (`glpi-project/glpi`), mantendo o core limpo para facilitar atualizacoes e patches de seguranca do repositorio oficial sem conflitos de merge.

## Estrutura

- `Dockerfile` (raiz): Build multi-stage baseado em `php:8.5-cli-alpine` e `php:8.5-apache` (sempre atualizado na linha 8.5.x, mitigando CVEs antigos como PHP 8.5.3).
- `llsolutions/docker/files/`: Configuracoes de runtime oficiais (Apache, Supervisor, `000-glpi.ini` e scripts `/opt/glpi/*.sh`).
- `llsolutions/php/`:
  - `custom-config.ini`: Limites de memoria (`512M`), upload (`64M`) e timezone (`America/Sao_Paulo`).
  - `zzz-llsolutions-session.ini`: `session.cookie_samesite = "Lax"` (preserva sessao ao abrir links de chamados via WhatsApp/Teams/e-mail).
- `llsolutions/assets/`: Logos (`ll-solutions-login.png`, `ll-solutions-blue.png`, `ll-solutions-og.png`), folhas de estilo (`ll-theme.css`, `ll-hightech.css`, `ll-sidebar.css`) e script (`ll-hightech.js`).
- `llsolutions/overrides/templates/`: Overrides de templates Twig (`head.html.twig` com Open Graph para WhatsApp, `login.html.twig` e `page_card_notlogged.html.twig`).

## Git Flow

1. `11.0/bugfixes`: Espelho limpo do upstream (`glpi-project/glpi`). Nao commitar alteracoes L&L nesta branch.
2. `ll/homolog`: Branch de homologacao conectada ao Coolify (`https://suporte-hml.llsolutions.com.br`).
3. `ll/main`: Branch de producao (`https://suporte.llsolutions.com.br`, apos promocao validada).
4. `feat/<nome>` / `fix/<nome>`: Novas features criadas a partir de `ll/homolog`, validadas via PR em `ll/homolog` e promovidas via PR para `ll/main`.

## Como Atualizar com o GLPI Oficial (Upstream)

```bash
git remote add upstream https://github.com/glpi-project/glpi.git  # apenas na primeira vez
git fetch upstream
git checkout 11.0/bugfixes
git merge --ff-only upstream/11.0/bugfixes
git push origin 11.0/bugfixes

git checkout ll/homolog
git merge 11.0/bugfixes
git push origin ll/homolog
```

O Coolify reconstruira a imagem automaticamente a partir de `ll/homolog`, aplicando o patch do GLPI + a versao mais recente de `php:8.5-apache` + todas as customizacoes de `llsolutions/`.
