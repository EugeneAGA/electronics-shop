# -*- coding: utf-8 -*-
import os
import json
import secrets
from datetime import date, timedelta
from functools import wraps
from urllib.parse import urlsplit

import psycopg2
from psycopg2.extras import RealDictCursor
from flask import (Flask, g, session, request, redirect, url_for,
                   render_template, flash, abort, jsonify)
from werkzeug.security import generate_password_hash, check_password_hash

app = Flask(__name__)
app.secret_key = os.environ.get("SHOP_SECRET_KEY") or secrets.token_hex(32)

DB_CONFIG = dict(dbname=os.getenv("PGDATABASE", "shop_db_3nf"), user=os.getenv("PGUSER", "postgres"),
                 host=os.getenv("PGHOST", "localhost"), port=os.getenv("PGPORT", "5432"))

STATUSES = {"new": ("Новый", "blue"), "processing": ("В обработке", "cyan"),
            "paid": ("Оплачен", "green"), "shipped": ("Отгружен", "violet"),
            "delivered": ("Доставлен", "green"), "cancelled": ("Отменён", "red")}
TRANSITIONS = {"new": ["processing", "cancelled"], "processing": ["cancelled"],
               "paid": ["shipped", "cancelled"], "shipped": ["delivered"],
               "delivered": [], "cancelled": []}
ROLES = {"client": "Клиент", "content_manager": "Контент-менеджер",
         "sales_manager": "Менеджер по продажам", "admin": "Администратор"}
def payment_methods():
    return {row["code"]: row["name"] for row in q("SELECT code, name FROM payment_methods ORDER BY code")}

def form_address():
    f = request.form
    keys = ("region", "locality_type", "locality", "street_type", "street", "house", "apartment")
    values = tuple(f.get(k, "").strip() for k in keys)
    if not any(values):
        return None
    if not all(values[i] for i in (1, 2, 3, 4, 5)):
        raise ValueError("Для доставки укажите населённый пункт, улицу, их типы и дом.")
    return q("SELECT resolve_address(%s,%s,%s,%s,%s,%s,%s) AS id", values, one=True)["id"]


# ---------- БД ----------
def db():
    if "db" not in g:
        g.db = psycopg2.connect(**DB_CONFIG)
    return g.db

@app.teardown_appcontext
def close_db(exc):
    d = g.pop("db", None)
    if d:
        d.close()

def q(sql, params=(), one=False):
    cur = db().cursor(cursor_factory=RealDictCursor)
    cur.execute(sql, params)
    rows = cur.fetchall()
    return (rows[0] if rows else None) if one else rows

def ex(sql, params=()):
    cur = db().cursor()
    cur.execute(sql, params)
    db().commit()
    return cur

# ---------- Фильтры шаблонов ----------
@app.template_filter("money")
def money(v):
    return f"{float(v):,.2f}".replace(",", " ") + " ₽"

@app.template_filter("dt")
def dt(v):
    return v.strftime("%d.%m.%Y %H:%M") if v else "—"

# ---------- Сессия / безопасность ----------
@app.before_request
def security():
    if "csrf" not in session:
        session["csrf"] = secrets.token_hex(16)
    if request.method == "POST" and request.form.get("csrf") != session["csrf"]:
        abort(400)

@app.context_processor
def inject():
    user = None
    unread = 0
    if session.get("uid"):
        user = q("SELECT user_id, full_name, email, role, address FROM user_details WHERE user_id=%s",
                 (session["uid"],), one=True)
        if user:
            unread = q("SELECT COUNT(*) c FROM notifications WHERE user_id=%s AND is_read=FALSE",
                       (user["user_id"],), one=True)["c"]
    cart = session.get("cart", {})
    return dict(current_user=user, unread=unread, csrf=session["csrf"],
                cart_count=sum(cart.values()), STATUSES=STATUSES, ROLES=ROLES, METHODS=payment_methods())

def login_required(f):
    @wraps(f)
    def w(*a, **kw):
        if not session.get("uid"):
            return redirect(url_for("login", next=request.path))
        return f(*a, **kw)
    return w

def role_required(*roles):
    def dec(f):
        @wraps(f)
        def w(*a, **kw):
            u = q("SELECT role FROM users WHERE user_id=%s", (session.get("uid"),), one=True)
            if not u or u["role"] not in roles:
                abort(403)
            return f(*a, **kw)
        return w
    return dec

def cart():
    return session.setdefault("cart", {})

# ---------- Авторизация ----------
@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        u = q("SELECT * FROM user_details WHERE email=%s", (request.form["email"].strip().lower(),), one=True)
        if u and u["password_hash"] != "placeholder" and check_password_hash(u["password_hash"], request.form["password"]):
            session["uid"] = u["user_id"]
            flash(f"Добро пожаловать, {u['full_name']}!", "success")
            next_page = request.args.get("next", "")
            parts = urlsplit(next_page)
            if next_page.startswith("/") and not next_page.startswith("//") and not parts.netloc and not parts.scheme and "\\" not in next_page:
                return redirect(next_page)
            return redirect(url_for("catalog"))
        flash("Неверный email или пароль.", "danger")
    return render_template("auth.html", mode="login")

@app.route("/register", methods=["GET", "POST"])
def register():
    if request.method == "POST":
        last = request.form["last_name"].strip()
        first = request.form["first_name"].strip()
        middle = request.form.get("middle_name", "").strip() or None
        email = request.form["email"].strip().lower()
        pwd = request.form["password"]
        if not last or not first or len(pwd) < 4 or "@" not in email:
            flash("Проверьте поля: имя от 3 символов, пароль от 4, корректный email.", "danger")
        elif q("SELECT 1 FROM users WHERE email=%s", (email,), one=True):
            flash("Email уже зарегистрирован.", "danger")
        else:
            try:
                aid = form_address()
                phone = request.form.get("phone", "").strip()
                phone_type_id = request.form.get("phone_type_id", type=int)
                user = q(
                    """INSERT INTO users (email,password_hash,last_name,first_name,middle_name,role,address_id)
                       VALUES (%s,%s,%s,%s,%s,'client',%s) RETURNING user_id""",
                    (email, generate_password_hash(pwd), last, first, middle, aid), one=True,
                )
                if phone:
                    db().cursor().execute(
                        "INSERT INTO phones (user_id,number,phone_type_id) VALUES (%s,%s,%s)",
                        (user["user_id"], phone, phone_type_id),
                    )
                db().commit()
            except (ValueError, psycopg2.Error) as err:
                db().rollback()
                flash(str(err).splitlines()[0], "danger")
                return render_template("auth.html", mode="register", phone_types=q("SELECT phone_type_id, name FROM phone_types ORDER BY name"))
            u = q("SELECT user_id FROM users WHERE email=%s", (email,), one=True)
            session["uid"] = u["user_id"]
            flash("Регистрация выполнена. Приятных покупок!", "success")
            return redirect(url_for("catalog"))
    return render_template("auth.html", mode="register", phone_types=q("SELECT phone_type_id, name FROM phone_types ORDER BY name"))

@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("catalog"))

# ---------- Каталог / товар ----------
@app.route("/")
def catalog():
    cat = request.args.get("category", type=int)
    search = request.args.get("q", "").strip()
    sort = request.args.get("sort", "name")
    in_stock = request.args.get("stock") == "1"
    orders_map = {"name": "p.name", "price_asc": "p.price", "price_desc": "p.price DESC", "new": "p.created_at DESC"}
    sql = """SELECT p.*, c.name AS category FROM products p
             JOIN categories c ON c.category_id=p.category_id WHERE p.is_active=TRUE"""
    params = []
    if cat:
        sql = """WITH RECURSIVE selected_categories AS (
                    SELECT category_id FROM categories WHERE category_id=%s
                    UNION
                    SELECT c.category_id FROM categories c
                    JOIN selected_categories parent ON c.parent_id=parent.category_id
                 ) """ + sql
        sql += " AND p.category_id IN (SELECT category_id FROM selected_categories)"
        params.append(cat)
    if search:
        sql += " AND (p.name ILIKE %s OR p.article ILIKE %s)"; params += [f"%{search}%", f"%{search}%"]
    if in_stock:
        sql += " AND p.stock_qty > 0"
    sql += " ORDER BY " + orders_map.get(sort, "p.name")
    products = q(sql, params)
    cats = q("SELECT * FROM categories ORDER BY name")
    return render_template("catalog.html", products=products, cats=cats,
                           cat=cat, search=search, sort=sort, in_stock=in_stock)

@app.route("/product/<int:pid>")
def product(pid):
    p = q("""SELECT p.*, c.name AS category, m.name AS manufacturer FROM products p
             JOIN categories c ON c.category_id=p.category_id
             LEFT JOIN manufacturers m ON m.manufacturer_id=p.manufacturer_id
             WHERE p.product_id=%s AND p.is_active=TRUE""", (pid,), one=True)
    if not p:
        abort(404)
    return render_template("product.html", p=p)

# ---------- Корзина / заказ ----------
@app.route("/cart")
def cart_view():
    ids = [int(k) for k in cart()]
    items = []
    total = 0
    if ids:
        rows = q("SELECT * FROM products WHERE product_id = ANY(%s) AND is_active=TRUE", (ids,))
        valid_cart = {}
        for r in rows:
            key = str(r["product_id"])
            qty = min(cart()[key], r["stock_qty"])
            if qty <= 0:
                continue
            valid_cart[key] = qty
            r["qty"] = qty
            r["sum"] = r["price"] * qty
            total += r["sum"]
            items.append(r)
        if valid_cart != cart():
            session["cart"] = valid_cart
            flash("Корзина обновлена с учётом текущих остатков.", "warning")
    return render_template("cart.html", items=items, total=total)

@app.route("/cart/add", methods=["POST"])
def cart_add():
    pid = request.form["pid"]
    qty = max(1, request.form.get("qty", 1, type=int))
    p = q("SELECT stock_qty, name FROM products WHERE product_id=%s AND is_active=TRUE", (int(pid),), one=True)
    if not p:
        abort(404)
    c = cart()
    new_qty = c.get(pid, 0) + qty
    if new_qty > p["stock_qty"]:
        flash(f"«{p['name']}»: на складе только {p['stock_qty']} шт.", "warning")
        new_qty = p["stock_qty"]
    if new_qty > 0:
        c[pid] = new_qty
        session.modified = True
        flash("Товар добавлен в корзину.", "success")
    return redirect(request.referrer or url_for("catalog"))

@app.route("/cart/update", methods=["POST"])
def cart_update():
    pid = request.form["pid"]
    qty = request.form.get("qty", 0, type=int)
    c = cart()
    if qty <= 0:
        c.pop(pid, None)
    else:
        p = q("SELECT stock_qty FROM products WHERE product_id=%s AND is_active=TRUE", (int(pid),), one=True)
        if p and p["stock_qty"] > 0:
            c[pid] = min(qty, p["stock_qty"])
        else:
            c.pop(pid, None)
    session.modified = True
    return redirect(url_for("cart_view"))

@app.route("/checkout", methods=["POST"])
@login_required
def checkout():
    c = cart()
    if not c:
        flash("Корзина пуста.", "warning")
        return redirect(url_for("catalog"))
    items = [{"product_id": int(k), "quantity": v} for k, v in c.items()]
    conn = db()
    try:
        cur = conn.cursor(cursor_factory=RealDictCursor)
        choice = request.form.get("delivery", "profile")
        if choice == "profile":
            address = q("SELECT address_id FROM users WHERE user_id=%s", (session["uid"],), one=True)["address_id"]
        elif choice == "new":
            address = form_address()
            if address is None:
                raise ValueError("Введите адрес доставки.")
        elif choice == "pickup":
            address = None
        else:
            raise ValueError("Неизвестный вариант доставки.")
        cur.execute("CALL create_order(%s,%s::integer,%s::jsonb,NULL)", (session["uid"], address, json.dumps(items)))
        oid = cur.fetchone()["p_order_id"]
        total = q("SELECT total_amount FROM orders WHERE order_id=%s", (oid,), one=True)["total_amount"]
        cur.execute("INSERT INTO payments (order_id, amount, method_code, status) VALUES (%s,%s,%s,'pending')",
                    (oid, total, request.form.get("method", "card")))
        conn.commit()
        session["cart"] = {}
        flash(f"Заказ №{oid} оформлен! Оплатите его в разделе «Мои заказы».", "success")
    except (ValueError, psycopg2.Error) as e:
        conn.rollback()
        flash(str(e).split("\n")[0], "danger")
    return redirect(url_for("my_orders"))

@app.route("/orders")
@login_required
def my_orders():
    rows = q("""SELECT o.*, (SELECT COUNT(*) FROM order_items WHERE order_id=o.order_id) AS positions,
                (SELECT status FROM payments WHERE order_id=o.order_id ORDER BY payment_id DESC LIMIT 1) AS pay_status
                FROM order_details o WHERE o.user_id=%s ORDER BY o.created_at DESC""", (session["uid"],))
    return render_template("orders.html", orders=rows)


@app.route("/order/<int:oid>")
@login_required
def order_view(oid):
    o = q("""SELECT o.*, u.full_name, u.email FROM order_details o
             JOIN user_details u ON u.user_id=o.user_id WHERE o.order_id=%s""", (oid,), one=True)
    if not o:
        abort(404)
    if o["user_id"] != session["uid"] and session_role() not in ("sales_manager", "admin"):
        abort(403)
    items = q("""SELECT oi.quantity, oi.unit_price, p.name, p.article FROM order_items oi
                 JOIN products p ON p.product_id=oi.product_id WHERE oi.order_id=%s""", (oid,))
    pays = q("SELECT p.*, pm.name AS method_name FROM payments p JOIN payment_methods pm ON pm.code=p.method_code WHERE order_id=%s ORDER BY payment_id", (oid,))
    return render_template("order.html", o=o, items=items, pays=pays, TRANSITIONS=TRANSITIONS)


@app.route("/notifications")
@login_required
def notifications_view():
    rows = q("SELECT * FROM notifications WHERE user_id=%s ORDER BY created_at DESC", (session["uid"],))
    return render_template("notifications.html", rows=rows)


@app.route("/order/<int:oid>/pay", methods=["POST"])
@login_required
def pay_order(oid):
    o = q("SELECT * FROM orders WHERE order_id=%s AND user_id=%s", (oid, session["uid"]), one=True)
    if not o:
        abort(404)
    p = q("SELECT payment_id FROM payments WHERE order_id=%s AND status='pending'", (oid,), one=True)
    if p:
        ex("UPDATE payments SET status='completed', paid_at=now() WHERE payment_id=%s", (p["payment_id"],))
    else:
        ex("INSERT INTO payments (order_id, amount, method_code, status, paid_at) VALUES (%s,%s,'card','completed',now())",
           (oid, o["total_amount"]))
    flash(f"Заказ №{oid} оплачен. Остатки списаны автоматически.", "success")
    return redirect(url_for("my_orders"))

@app.route("/order/<int:oid>/cancel", methods=["POST"])
@login_required
def cancel_order(oid):
    o = q("SELECT status FROM orders WHERE order_id=%s AND user_id=%s", (oid, session["uid"]), one=True)
    if not o:
        abort(404)
    if o["status"] in ("new", "processing", "paid"):
        ex("UPDATE orders SET status='cancelled' WHERE order_id=%s", (oid,))
        flash(f"Заказ №{oid} отменён.", "warning")
    else:
        flash("Этот заказ уже нельзя отменить.", "danger")
    return redirect(url_for("my_orders"))

# ---------- Уведомления ----------
@app.route("/api/notifications")
@login_required
def api_notifications():
    rows = q("SELECT notification_id, message, is_read, created_at FROM notifications WHERE user_id=%s ORDER BY created_at DESC LIMIT 12", (session["uid"],))
    return jsonify([dict(r, created_at=r["created_at"].strftime("%d.%m %H:%M")) for r in rows])

@app.route("/notifications/read", methods=["POST"])
@login_required
def read_notifications():
    ex("UPDATE notifications SET is_read=TRUE WHERE user_id=%s", (session["uid"],))
    return redirect(request.referrer or url_for("catalog"))

# ---------- Детали заказа (drawer) ----------
@app.route("/api/order/<int:oid>")
@login_required
def api_order(oid):
    o = q("""SELECT o.*, u.full_name, u.email FROM order_details o JOIN user_details u ON u.user_id=o.user_id WHERE o.order_id=%s""", (oid,), one=True)
    if not o:
        abort(404)
    staff = session_role() in ("sales_manager", "admin")
    if o["user_id"] != session["uid"] and not staff:
        abort(403)
    items = q("""SELECT oi.quantity, oi.unit_price, p.name, p.article FROM order_items oi
                 JOIN products p ON p.product_id=oi.product_id WHERE oi.order_id=%s""", (oid,))
    pays = q("SELECT p.*, pm.name AS method_name FROM payments p JOIN payment_methods pm ON pm.code=p.method_code WHERE order_id=%s ORDER BY payment_id", (oid,))
    label, color = STATUSES[o["status"]]
    return jsonify(
        id=o["order_id"], client=o["full_name"], email=o["email"], address=o["delivery_address"],
        status=o["status"], label=label, color=color, total=float(o["total_amount"]),
        created=o["created_at"].strftime("%d.%m.%Y %H:%M"),
        items=[dict(name=i["name"], article=i["article"], qty=i["quantity"],
                    price=float(i["unit_price"]), sum=float(i["unit_price"]) * i["quantity"]) for i in items],
        payments=[dict(id=p["payment_id"], amount=float(p["amount"]), method=p["method_name"],
                       status=p["status"], paid_at=p["paid_at"].strftime("%d.%m.%Y %H:%M") if p["paid_at"] else None) for p in pays],
        transitions=[dict(value=s, label=STATUSES[s][0]) for s in TRANSITIONS[o["status"]]],
        can_manage=staff, is_owner=o["user_id"] == session["uid"])

def session_role():
    u = q("SELECT role FROM users WHERE user_id=%s", (session.get("uid"),), one=True)
    return u["role"] if u else None

# ---------- Панель: товары и категории ----------
@app.route("/panel")
@login_required
def panel():
    r = session_role()
    return redirect(url_for({"admin": "panel_users", "content_manager": "panel_products",
                             "sales_manager": "panel_orders"}.get(r, "catalog")))

@app.route("/panel/products")
@role_required("content_manager", "admin")
def panel_products():
    search = request.args.get("q", "").strip()
    show = request.args.get("show", "active")
    sql = """SELECT p.*, c.name AS category FROM products p JOIN categories c ON c.category_id=p.category_id WHERE 1=1"""
    params = []
    if show == "active":
        sql += " AND p.is_active=TRUE"
    elif show == "archive":
        sql += " AND p.is_active=FALSE"
    if search:
        sql += " AND (p.name ILIKE %s OR p.article ILIKE %s)"; params += [f"%{search}%", f"%{search}%"]
    sql += " ORDER BY p.product_id DESC"
    return render_template("panel/products.html", products=q(sql, params),
                           cats=q("SELECT * FROM categories ORDER BY name"),
                           mans=q("SELECT * FROM manufacturers ORDER BY name"),
                           search=search, show=show, edit=None)

@app.route("/panel/products/save", methods=["POST"])
@role_required("content_manager", "admin")
def product_save():
    f = request.form
    pid = f.get("pid", type=int)
    man_id = f.get("manufacturer_id", type=int)
    new_man = f.get("new_manufacturer", "").strip()
    if new_man:
        ex("INSERT INTO manufacturers (name) VALUES (%s) ON CONFLICT (name) DO NOTHING", (new_man,))
        man_id = q("SELECT manufacturer_id FROM manufacturers WHERE name=%s", (new_man,), one=True)["manufacturer_id"]
    try:
        if pid:
            ex("""UPDATE products SET article=%s, name=%s, description=%s, category_id=%s,
                  manufacturer_id=%s, price=%s WHERE product_id=%s""",
               (f["article"], f["name"], f["description"], f.get("category_id", type=int), man_id, f.get("price", type=float), pid))
            flash("Товар обновлён.", "success")
        else:
            ex("""INSERT INTO products (article, name, description, category_id, manufacturer_id, price, stock_qty)
                  VALUES (%s,%s,%s,%s,%s,%s,%s)""",
               (f["article"], f["name"], f["description"], f.get("category_id", type=int), man_id,
                f.get("price", type=float), f.get("stock_qty", 0, type=int)))
            flash("Товар добавлен в каталог.", "success")
    except psycopg2.Error as e:
        db().rollback()
        flash("Ошибка: " + str(e).split("\n")[0], "danger")
    return redirect(url_for("panel_products"))

@app.route("/panel/products/<int:pid>/edit")
@role_required("content_manager", "admin")
def product_edit(pid):
    p = q("SELECT * FROM products WHERE product_id=%s", (pid,), one=True)
    if not p:
        abort(404)
    return render_template("panel/products.html", products=[], edit=p,
                           cats=q("SELECT * FROM categories ORDER BY name"),
                           mans=q("SELECT * FROM manufacturers ORDER BY name"), search="", show="active")

@app.route("/panel/products/archive", methods=["POST"])
@role_required("content_manager", "admin")
def product_archive():
    ids = request.form.getlist("ids", type=int)
    state = request.form.get("state") == "1"
    if ids:
        ex("UPDATE products SET is_active=%s WHERE product_id = ANY(%s)", (state, ids))
        flash(("Возвращено в каталог: " if state else "В архив: ") + str(len(ids)), "success")
    return redirect(url_for("panel_products"))

@app.route("/panel/categories", methods=["GET", "POST"])
@role_required("content_manager", "admin")
def panel_categories():
    if request.method == "POST":
        f = request.form
        cid = f.get("cid", type=int)
        parent = f.get("parent_id", type=int) or None
        try:
            if cid:
                ex("UPDATE categories SET name=%s, parent_id=%s, description=%s WHERE category_id=%s",
                   (f["name"], parent, f["description"], cid))
                flash("Категория обновлена.", "success")
            else:
                ex("INSERT INTO categories (name, parent_id, description) VALUES (%s,%s,%s)",
                   (f["name"], parent, f["description"]))
                flash("Категория создана.", "success")
        except psycopg2.Error as e:
            db().rollback()
            flash("Ошибка: " + str(e).split("\n")[0], "danger")
        return redirect(url_for("panel_categories"))
    cats = q("""SELECT c.*, p.name AS parent, (SELECT COUNT(*) FROM products WHERE category_id=c.category_id) AS cnt
                FROM categories c LEFT JOIN categories p ON p.category_id=c.parent_id ORDER BY c.category_id""")
    return render_template("panel/categories.html", cats=cats)

@app.route("/panel/categories/<int:cid>/delete", methods=["POST"])
@role_required("content_manager", "admin")
def category_delete(cid):
    cnt = q("SELECT COUNT(*) c FROM products WHERE category_id=%s", (cid,), one=True)["c"]
    if cnt:
        flash(f"Нельзя удалить: в категории {cnt} товаров.", "danger")
    else:
        ex("DELETE FROM categories WHERE category_id=%s", (cid,))
        flash("Категория удалена.", "success")
    return redirect(url_for("panel_categories"))

# ---------- Панель: заказы и склад ----------
@app.route("/panel/orders")
@role_required("sales_manager", "admin")
def panel_orders():
    st = request.args.get("status", "")
    search = request.args.get("q", "").strip()
    sql = """SELECT o.*, u.full_name, u.email,
             (SELECT COUNT(*) FROM order_items WHERE order_id=o.order_id) AS positions
             FROM order_details o JOIN user_details u ON u.user_id=o.user_id WHERE 1=1"""
    params = []
    if st:
        sql += " AND o.status=%s"; params.append(st)
    if search:
        sql += " AND (u.full_name ILIKE %s OR o.order_id::text ILIKE %s)"; params += [f"%{search}%", f"%{search}%"]
    sql += " ORDER BY o.created_at DESC"
    counts = q("SELECT status, COUNT(*) c FROM orders GROUP BY status")
    return render_template("panel/orders.html", orders=q(sql, params), st=st, search=search,
                           counts={r["status"]: r["c"] for r in counts}, TRANSITIONS=TRANSITIONS)

@app.route("/panel/orders/<int:oid>/status", methods=["POST"])
@role_required("sales_manager", "admin")
def order_status(oid):
    o = q("SELECT status FROM orders WHERE order_id=%s", (oid,), one=True)
    new = request.form["status"]
    if not o or new not in TRANSITIONS[o["status"]]:
        flash("Недопустимый переход статуса.", "danger")
    else:
        try:
            ex("UPDATE orders SET status=%s WHERE order_id=%s", (new, oid))
            flash(f"Заказ №{oid}: статус «{STATUSES[new][0]}». Клиент уведомлён.", "success")
        except psycopg2.Error as e:
            db().rollback()
            flash(str(e).split("\n")[0], "danger")
    return redirect(url_for("panel_orders"))

@app.route("/panel/payments/<int:pid>/complete", methods=["POST"])
@role_required("sales_manager", "admin")
def payment_complete(pid):
    ex("UPDATE payments SET status='completed', paid_at=now() WHERE payment_id=%s AND status='pending'", (pid,))
    flash("Платёж подтверждён, заказ оплачен.", "success")
    return redirect(request.referrer or url_for("panel_orders"))

@app.route("/panel/stock", methods=["GET", "POST"])
@role_required("sales_manager", "admin")
def panel_stock():
    if request.method == "POST":
        try:
            ex("CALL add_stock(%s,%s,%s)", (request.form.get("pid", type=int),
               request.form.get("qty", type=int), request.form.get("note") or None))
            flash("Поступление оформлено, остаток увеличен.", "success")
        except psycopg2.Error as e:
            db().rollback()
            flash(str(e).split("\n")[0], "danger")
        return redirect(url_for("panel_stock"))
    products = q("SELECT product_id, article, name, stock_qty FROM products WHERE is_active=TRUE ORDER BY stock_qty")
    moves = q("""SELECT m.*, p.name FROM stock_movements m JOIN products p ON p.product_id=m.product_id
                 ORDER BY m.created_at DESC LIMIT 15""")
    low = q("SELECT * FROM v_low_stock")
    return render_template("panel/stock.html", products=products, moves=moves, low=low)

# ---------- Панель: пользователи и отчёты ----------
@app.route("/panel/users", methods=["GET", "POST"])
@role_required("admin")
def panel_users():
    if request.method == "POST":
        f = request.form
        uid = f.get("uid", type=int)
        try:
            if uid:
                if uid == session["uid"]:
                    flash("Нельзя менять собственную роль.", "danger")
                else:
                    ex("UPDATE users SET role=%s WHERE user_id=%s", (f["role"], uid))
                    flash("Пользователь обновлён.", "success")
            else:
                ex("INSERT INTO users (email, password_hash, last_name, first_name, middle_name, role) VALUES (%s,%s,%s,%s,%s,%s)",
                   (f["email"].strip().lower(), generate_password_hash(f["password"]), f["last_name"].strip(), f["first_name"].strip(), f.get("middle_name","").strip() or None, f["role"]))
                flash("Пользователь создан.", "success")
        except psycopg2.Error as e:
            db().rollback()
            flash("Ошибка: " + str(e).split("\n")[0], "danger")
        return redirect(url_for("panel_users"))
    users = q("""SELECT u.*, (SELECT COUNT(*) FROM orders WHERE user_id=u.user_id) AS orders_cnt
                 FROM user_details u ORDER BY u.user_id""")
    return render_template("panel/users.html", users=users)

@app.route("/panel/users/<int:uid>/delete", methods=["POST"])
@role_required("admin")
def user_delete(uid):
    if uid == session["uid"]:
        flash("Нельзя удалить себя.", "danger")
    elif q("SELECT COUNT(*) c FROM orders WHERE user_id=%s", (uid,), one=True)["c"]:
        flash("Нельзя удалить: у пользователя есть заказы.", "danger")
    else:
        ex("DELETE FROM users WHERE user_id=%s", (uid,))
        flash("Пользователь удалён.", "success")
    return redirect(url_for("panel_users"))

@app.route("/panel/reports")
@role_required("admin", "sales_manager")
def panel_reports():
    try:
        d_to = date.fromisoformat(request.args.get("to") or date.today().isoformat())
        d_from = date.fromisoformat(request.args.get("from") or (date.today() - timedelta(days=30)).isoformat())
        if d_from > d_to:
            raise ValueError("Конечная дата должна быть не раньше начальной.")
    except ValueError:
        flash("Укажите корректный период отчёта.", "warning")
        return redirect(url_for("panel_reports"))
    d_from, d_to = d_from.isoformat(), d_to.isoformat()
    report = q("SELECT * FROM sales_report(%s,%s)", (d_from, d_to))
    top = sorted(report, key=lambda row: row["revenue"], reverse=True)[:6]
    low = q("SELECT * FROM v_low_stock")
    totals = q("""SELECT COUNT(*) AS orders, COALESCE(SUM(total_amount),0) AS revenue,
                  COALESCE(AVG(total_amount),0) AS avg_check FROM orders
                  WHERE status IN ('paid','shipped','delivered') AND created_at::date BETWEEN %s AND %s""",
               (d_from, d_to), one=True)
    return render_template("panel/reports.html", report=report, top=top, low=low,
                           totals=totals, d_from=d_from, d_to=d_to)

# ---------- Ошибки ----------
@app.errorhandler(400)
@app.errorhandler(403)
@app.errorhandler(404)
def err(e):
    return render_template("error.html", code=e.code,
                           msg={400: "Некорректный запрос.", 403: "Недостаточно прав.",
                                404: "Страница не найдена."}.get(e.code, "Ошибка.")), e.code

if __name__ == "__main__":
    from setup_db import install
    try:
        install()
    except (psycopg2.Error, ValueError) as err:
        print("Не удалось подключить базу:", err)
        raise SystemExit(1)
    except UnicodeDecodeError:
        print("Не удалось прочитать ответ PostgreSQL. Проверьте параметры подключения.")
        raise SystemExit(1)
    app.run()