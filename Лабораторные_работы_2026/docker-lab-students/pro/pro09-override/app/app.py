import os
from contextlib import closing

import psycopg2
from flask import Flask, render_template_string

app = Flask(__name__)
TITLE = "Пользователи"


@app.get("/")
def index():
    with closing(psycopg2.connect(
        host="db",
        dbname=os.environ["POSTGRES_DB"],
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        connect_timeout=3,
    )) as connection:
        with connection.cursor() as cursor:
            cursor.execute("SELECT name FROM users ORDER BY id;")
            users = cursor.fetchall()

    return render_template_string(
        """<!doctype html>
<html lang="ru">
<head><meta charset="utf-8"><title>{{ title }}</title></head>
<body>
  <h1>{{ title }}</h1>
  <p>Режим: {{ mode }}</p>
  <ul>{% for user in users %}<li>{{ user[0] }}</li>{% endfor %}</ul>
</body>
</html>""",
        title=TITLE,
        mode="dev" if app.debug else "prod",
        users=users,
    )
