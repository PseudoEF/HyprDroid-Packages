# Публикация пакетов

1. После согласования создайте публичный репозиторий и включите успешный PR CI для main. Правила независимого ревью указаны ниже.
2. После требуемых проверок возьмите точный коммит из main и запустите `python3 tools/package.py build modules/hello-tile dist`.
3. На доверенной машине создайте ключ Ed25519 вне рабочего дерева или возьмите уже утверждённый ключ. Утвердите ID ключа, raw 32-byte публичный ключ и минимальную начальную ревизию для APK.
4. Выпустите артефакт под тегом `hello-tile-v1.0.0` и именем `hello-tile-1.0.0.hyp`. Каждый опубликованный архив версии неизменяем.
5. Подпишите каталог вне CI PR. При следующей публикации повышайте ревизию и передавайте предыдущий проверенный `catalog.payload.json` через `--previous-payload`.

```sh
python3 tools/package.py catalog --key /secure/publisher.pem --key-id github-v1 \
  --revision 1 dist dist/hello-tile-1.0.0.hyp
```

6. Добавьте только `catalog.json` в релиз фиксированного тега `catalog-v1`. Сохраните проверенную копию payload для следующей публикации. Каталог публикуется после бинарных релизов.

Архив `.hyp` — ZIP с корневым UTF-8 manifest.json и Lua entry. Подпись артефакта Ed25519 покрывает точные байты ZIP. Конверт каталога содержит keyId, Base64 payload и hex signature. Ed25519 подписывает ASCII-префикс `HyprDroid catalog v1` с LF, за которым идут точные декодированные байты payload. Payload содержит schemaVersion, repository, возрастающую revision и записи packages. Каждая запись включает полный manifest, sha256, signature, url и status. Для отзыва передайте предыдущий payload, повышенную ревизию и `--revoke <package-id>` при подписи. Не удаляйте старые ID из каталога.

PR CI обладает только правами чтения, собирает пакеты и проверяет целостность ZIP. Публикация выполняется вручную после успешного CI и подтверждения владельца. Закрытый ключ и учётные данные публикации никогда не доступны PR.

## First-party and community packages

Owner-authored first-party packages require explicit owner approval, successful CI, artifact
verification and the trusted publisher signature. Independent review is required for community
packages in addition to CI, verification and signing. Community publication remains closed
until its review process is available.

Keep `catalog-v1/catalog.json` as the API v1 compatibility endpoint. The mixed API catalogue
continues the same signed revision history at `catalog-v2/catalog.json`. Archive each signed
revision as `catalog-r<N>.json` and upload it only after verifying every referenced release asset.

## Скрипт публикации

`tools/publish-official.sh <ключ> <ревизия> <id>...` выполняет шаги выше одной командой: проверяет
контракты, собирает архивы и печатает их SHA-256 для сверки с `OfficialV2Packages.kt`, берёт
предыдущий payload из релиза `catalog-v2`, подписывает новую ревизию, после подтверждения `yes`
создаёт релизы модулей и загружает `catalog.json` и `catalog-r<N>.json`. Запускать из чистой копии
`origin/main` после зелёного CI. Ключ остаётся по своему пути и не печатается.

## Смена ключа издателя (2026-12-04)

Закрытый ключ `github-v1` утерян. Новый ключ — `github-v2`, открытая часть
`92e67f0a23e7089f96f80e903d5ad2bacb6a46bf6f73f6bb9916711bc12defa5`. Ревизия 3 переподписывает все
опубликованные архивы без изменения байтов (`--resign`; инструмент требует все архивы и запрещает
другой SHA-256 у той же версии) и добавляет новые модули:

    RESIGN=1 sh tools/publish-official.sh ~/.hyp-keys/github-v2.pem 3 all

HyprDroid с ключом `github-v2` читает сохранённые под `github-v1` каталог и подтверждения установки,
но принимает обновления только с подписью `github-v2`. Сборки со старым ключом продолжают работать на
сохранённой ревизии 2 и не получают ревизию 3. `catalog-v1` (только Hello Tile, тестовые сборки) не
переподписан.
