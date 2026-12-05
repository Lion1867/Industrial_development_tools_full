import os
from contextlib import closing

import psycopg2
from flask import Flask, render_template_string
from redis import Redis

app = Flask(__name__)
cache = Redis(
    host=os.environ["REDIS_HOST"],
    port=int(os.environ["REDIS_PORT"]),
    password=os.environ["REDIS_PASSWORD"],
    socket_timeout=5,
)
COUNTER_KEY = "page_visits"


@app.get("/")
def index():
    with closing(psycopg2.connect(
        host=os.environ["POSTGRES_HOST"],
        port=int(os.environ["POSTGRES_PORT"]),
        dbname=os.environ["POSTGRES_DB"],
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        connect_timeout=5,
    )) as connection:
        with connection.cursor() as cursor:
            cursor.execute("SELECT name FROM users ORDER BY id")
            users = [row[0] for row in cursor.fetchall()]

    visits = cache.incr(COUNTER_KEY)
    return render_template_string(
        """<!doctype html>
<html lang="ru">
<head><meta charset="utf-8"><title>Пользователи и посещения</title></head>
<body>
  <h1>Пользователи</h1>
  <ul>{% for user in users %}<li>{{ user }}</li>{% endfor %}</ul>
  <p>Посещений главной страницы: <strong id="visits">{{ visits }}</strong></p>
</body>
</html>""",
        users=users,
        visits=visits,
    )
