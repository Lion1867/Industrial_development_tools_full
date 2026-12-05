# Pro 1. Диета образа

**Цель:** уменьшить размер образа веб-приложения из lab2/task04 как минимум
в 2 раза и доказать это цифрами.

## Условия

- Приложение должно работать как раньше (стек поднимается, список
  пользователей отдаётся).
- Сравните `docker images` до и после.

## Что исследовать

- Чем отличаются базовые образы `python:3.8`, `python:3.8-slim`,
  `python:3.8-alpine` — соберите на каждом, сравните размеры;
- кэш pip (`--no-cache-dir`), число слоёв, `.dockerignore`;
- почему на alpine иногда всё ломается (подсказка: musl vs glibc).

## Критерий приёмки

Таблица «образ → размер» для минимум двух вариантов + работающее
приложение на самом маленьком. Письменный вывод: чем пожертвовали
ради размера.

## Повторение сборок

В папке сохранены приложение и список версий пакетов из проверенного образа.
Один Dockerfile использован для трёх базовых образов. В Dockerfile.cache
отличается только флаг кэша pip.

```bash
docker build -t pro01-web:slim .
docker build --build-arg PYTHON_BASE=python:3.8 -t pro01-web:full .
docker build --build-arg PYTHON_BASE=python:3.8-alpine -t pro01-web:alpine .
docker build -f Dockerfile.cache --build-arg PYTHON_BASE=python:3.8-alpine -t pro01-web:alpine-cache .
docker images pro01-web
```

Запуск образа Alpine вместе с PostgreSQL и проверка страницы:

```bash
docker compose up -d --wait
curl -fsS http://127.0.0.1:5002/
docker compose down
```

Локальный пароль PostgreSQL совпадает с учебным паролем из исходного приложения.
