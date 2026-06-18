import os
from flask import Flask, jsonify
from db import get_connection, ensure_schema, query_users

def create_app():
    app = Flask(__name__)
    app.config.from_mapping(
        database_host=os.getenv("POSTGRES_HOST", "postgres"),
        database_port=os.getenv("POSTGRES_PORT", "5432"),
        database_name=os.getenv("POSTGRES_DB", "appdb"),
        database_user=os.getenv("POSTGRES_USER", "appuser"),
        database_password=os.getenv("POSTGRES_PASSWORD", ""),
    )

    with get_connection(app.config) as conn:
        ensure_schema(conn)

    @app.route("/health", methods=["GET"])
    def health():
        try:
            with get_connection(app.config) as conn:
                with conn.cursor() as cursor:
                    cursor.execute("SELECT 1")
                    cursor.fetchone()
        except Exception:
            return jsonify({"status": "unavailable"}), 503
        return jsonify({"status": "ok"})

    @app.route("/users", methods=["GET"])
    def users():
        with get_connection(app.config) as conn:
            rows = query_users(conn)
        return jsonify([
            {"id": row[0], "username": row[1], "email": row[2]}
            for row in rows
        ])

    return app

app = create_app()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
