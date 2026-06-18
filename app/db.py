import psycopg2


def get_connection(config):
    return psycopg2.connect(
        host=config["database_host"],
        port=config["database_port"],
        dbname=config["database_name"],
        user=config["database_user"],
        password=config["database_password"],
        connect_timeout=5,
    )


def ensure_schema(conn):
    with conn.cursor() as cursor:
        cursor.execute(
            """
            CREATE TABLE IF NOT EXISTS users (
                id SERIAL PRIMARY KEY,
                username TEXT NOT NULL,
                email TEXT NOT NULL UNIQUE
            )
            """
        )
        cursor.execute(
            """
            INSERT INTO users (username, email)
            SELECT u.username, u.email
            FROM (VALUES
                ('alice', 'alice@example.com'),
                ('bob', 'bob@example.com')
            ) AS u(username, email)
            ON CONFLICT (email) DO NOTHING
            """
        )
        conn.commit()


def query_users(conn):
    with conn.cursor() as cursor:
        cursor.execute("SELECT id, username, email FROM users ORDER BY id")
        return cursor.fetchall()
