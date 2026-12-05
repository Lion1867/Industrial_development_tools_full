# Pro 9. Compose override: dev и prod

**Цель:** одна кодовая база — два окружения, без копипасты compose-файла.

## Задача

Для стека из lab2 (или pro03) сделайте:

1. `docker-compose.yml` — общая база (то, что одинаково везде).
2. `docker-compose.override.yml` — dev-окружение: код приложения
   смонтирован томом внутрь контейнера (правки видны без пересборки),
   включён debug, порт приложения наружу.
3. `docker-compose.prod.yml` — prod: образ тянется из реестра
   (не build), `restart: always`, лимиты ресурсов из pro06, секреты
   только через env-файл, который НЕ коммитится.
4. Команды запуска: dev — просто `docker compose up`; prod —
   `docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d`.

## Критерий приёмки

Обе конфигурации поднимаются; в dev правка `app.py` видна без пересборки,
в prod — `docker compose config` показывает итоговый объединённый файл.
Ответ: как именно compose объединяет несколько файлов (что перекрывает
что)?

## Запуск решения

Для каждого окружения нужен свой файл с параметрами PostgreSQL. При первом запуске
можно создать оба файла так:

```bash
umask 077
for mode in dev prod; do
  if [ ! -e ".env.$mode" ]; then
    sed "s/replace_with_local_password/$(openssl rand -hex 24)/" .env.example > ".env.$mode"
  fi
done
```

Разработка:

```bash
docker compose up
```

Страница доступна по адресу http://127.0.0.1:5009/. Изменение заголовка в
`app/app.py` подхватывается Flask после сохранения файла. Режим разработки
использует собственный проект и том PostgreSQL.

Подготовка локального реестра и публикация образа выполняются один раз для тега
`1.0`. Если контейнер `pro09-registry` уже создан, достаточно запустить его
командой `docker start pro09-registry`.

```bash
docker run -d --name pro09-registry -p 127.0.0.1:5099:5000 \
  -v pro09-registry-data:/var/lib/registry registry:2
docker compose build web
docker tag pro09-dev-web localhost:5099/pro09-web:1.0
docker push localhost:5099/pro09-web:1.0
```

Запуск prod и просмотр объединённой конфигурации с маскировкой пароля:

```bash
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
docker compose -f docker-compose.yml -f docker-compose.prod.yml config \
  | sed -E 's/(POSTGRES_PASSWORD:).*/\1 [скрыто]/'
```

Страница prod доступна по адресу http://127.0.0.1:5010/. Её обслуживает
Gunicorn. Порт PostgreSQL доступен только внутри сети Compose, а локальный
реестр и оба веб-порта привязаны к 127.0.0.1.

Окружения останавливаются независимо:

```bash
docker compose down
docker compose -f docker-compose.yml -f docker-compose.prod.yml down
```
