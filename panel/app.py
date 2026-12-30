#!/usr/bin/python3
import json, os, secrets, time, subprocess
from functools import wraps
from flask import Flask, request, session, redirect, url_for, render_template_string, abort
from werkzeug.security import check_password_hash, generate_password_hash

app = Flask(__name__)
app.secret_key = os.environ.get("C700_FLASK_SECRET") or secrets.token_hex(32)
app.config.update(SESSION_COOKIE_SECURE=True, SESSION_COOKIE_HTTPONLY=True, SESSION_COOKIE_SAMESITE="Lax", MAX_CONTENT_LENGTH=16384)
STATE = "/var/lib/debian-c700/panel.json"
attempts = {}

def state():
    with open(STATE, encoding="utf-8") as f:
        return json.load(f)

def save(data):
    tmp = STATE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f)
    os.chmod(tmp, 0o600)
    os.replace(tmp, STATE)

def csrf_token():
    if "csrf" not in session: session["csrf"] = secrets.token_urlsafe(32)
    return session["csrf"]

def valid_csrf():
    return secrets.compare_digest(session.get("csrf", ""), request.form.get("csrf", ""))

def logged_in(fn):
    @wraps(fn)
    def wrapped(*a, **kw):
        if not session.get("ok"):
            return redirect(url_for("login"))
        return fn(*a, **kw)
    return wrapped

PAGE = """<!doctype html><html lang="pt-br"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Debian C700</title>
<style>body{margin:0;background:#111;color:#eee;font:16px system-ui}main{max-width:760px;margin:8vh auto;padding:24px}section{background:#202020;border:1px solid #333;border-radius:12px;padding:22px;margin:14px 0}input,button{box-sizing:border-box;width:100%;padding:12px;margin:8px 0;background:#292929;color:#fff;border:1px solid #555;border-radius:7px}button{background:#ddd;color:#111;font-weight:700}small{color:#aaa}.error{color:#ff9c9c}</style>
<main><h1>Debian C700</h1><p><small>Painel local • acesso pela rede privada</small></p>{% if error %}<p class="error">{{error}}</p>{% endif %}{{body|safe}}</main></html>"""

@app.route("/", methods=["GET"])
def index():
    return redirect(url_for("dashboard") if session.get("ok") else url_for("login"))

@app.route("/login", methods=["GET","POST"])
def login():
    error = ""
    if request.method == "POST":
        if not valid_csrf(): abort(400)
        ip = request.remote_addr or "unknown"
        now = time.time()
        attempts[ip] = [t for t in attempts.get(ip, []) if now-t < 300]
        if len(attempts[ip]) >= 8:
            abort(429)
        data = state()
        if check_password_hash(data["password_hash"], request.form.get("password","")):
            session.clear(); session["ok"] = True
            return redirect(url_for("change_password") if data.get("must_change", True) else url_for("dashboard"))
        attempts[ip].append(now); error = "Senha incorreta."
    body = f'<section><h2>Entrar</h2><form method="post"><input type="hidden" name="csrf" value="{csrf_token()}"><input name="password" type="password" autocomplete="current-password" placeholder="Senha do painel" required><button>Entrar</button></form></section>'
    return render_template_string(PAGE, body=body, error=error, csrf=csrf_token())

@app.route("/change-password", methods=["GET","POST"])
@logged_in
def change_password():
    error = ""
    if request.method == "POST":
        if not valid_csrf(): abort(400)
        a,b = request.form.get("password",""), request.form.get("confirm","")
        if len(a) < 12: error = "Use pelo menos 12 caracteres."
        elif a != b: error = "As senhas não coincidem."
        else:
            data=state(); data["password_hash"]=generate_password_hash(a); data["must_change"]=False; save(data)
            return redirect(url_for("dashboard"))
    body = f'<section><h2>Trocar senha inicial</h2><p>Defina uma senha nova antes de continuar.</p><form method="post"><input type="hidden" name="csrf" value="{csrf_token()}"><input name="password" type="password" minlength="12" placeholder="Nova senha (12+ caracteres)" required><input name="confirm" type="password" minlength="12" placeholder="Confirme a senha" required><button>Salvar senha</button></form></section>'
    return render_template_string(PAGE, body=body, error=error, csrf=csrf_token())

@app.route("/dashboard")
@logged_in
def dashboard():
    mem = "indisponível"
    try:
        for line in open("/proc/meminfo"):
            if line.startswith("MemAvailable:"):
                mem = line.split(":",1)[1].strip(); break
    except OSError: pass
    try: uptime = open("/proc/uptime").read().split()[0]
    except OSError: uptime = "?"
    try: ips = subprocess.check_output(["hostname","-I"], text=True, timeout=2).strip()
    except Exception: ips = "indisponível"
    body = f'<section><h2>Estado do servidor</h2><p><b>Host:</b> debian-c700</p><p><b>Tempo ligado:</b> {uptime} s</p><p><b>Memória disponível:</b> {mem}</p><p><b>Endereços IP:</b> {ips or "indisponível"}</p><p><b>SSH:</b> configurado separadamente por chave pública</p></section><p><a href="/logout" style="color:#ddd">Sair</a></p>'
    return render_template_string(PAGE, body=body, error="")

@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))

if __name__ == "__main__":
    from waitress import serve
    serve(app, host="127.0.0.1", port=8080)
