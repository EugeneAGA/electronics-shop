BEGIN;
SET LOCAL search_path=public,pg_catalog;

CREATE TABLE locality_types (
    locality_type_id serial PRIMARY KEY, name text NOT NULL UNIQUE CHECK (btrim(name) <> '')
);
CREATE TABLE street_types (
    street_type_id serial PRIMARY KEY, name text NOT NULL UNIQUE CHECK (btrim(name) <> '')
);
CREATE TABLE localities (
    locality_id serial PRIMARY KEY, locality_type_id integer NOT NULL REFERENCES locality_types,
    region text NOT NULL DEFAULT '', name text NOT NULL CHECK (btrim(name) <> ''),
    UNIQUE (region, locality_type_id, name)
);
CREATE TABLE streets (
    street_id serial PRIMARY KEY, locality_id integer REFERENCES localities,
    street_type_id integer NOT NULL REFERENCES street_types, name text NOT NULL CHECK (btrim(name) <> ''),
    UNIQUE NULLS NOT DISTINCT (locality_id, street_type_id, name)
);
CREATE TABLE addresses (
    address_id serial PRIMARY KEY, street_id integer NOT NULL REFERENCES streets,
    house text NOT NULL CHECK (btrim(house) <> ''), apartment text,
    UNIQUE NULLS NOT DISTINCT (street_id, house, apartment)
);
CREATE TABLE payment_methods (
    code varchar(20) PRIMARY KEY, name text NOT NULL UNIQUE
);
INSERT INTO payment_methods VALUES ('card','Карта'), ('cash','Наличные'), ('online','Онлайн');

CREATE FUNCTION resolve_address(p_region text, p_locality_type text, p_locality text,
    p_street_type text, p_street text, p_house text, p_apartment text)
RETURNS integer LANGUAGE plpgsql AS $$
DECLARE lt integer; st integer; loc integer; street integer; result integer;
BEGIN
    IF nullif(trim(p_locality),'') IS NOT NULL THEN
    INSERT INTO locality_types(name) VALUES(lower(trim(p_locality_type)))
    ON CONFLICT(name) DO UPDATE SET name=excluded.name RETURNING locality_type_id INTO lt;
    INSERT INTO localities(region,locality_type_id,name) VALUES(coalesce(trim(p_region),''),lt,trim(p_locality))
    ON CONFLICT(region,locality_type_id,name) DO UPDATE SET name=excluded.name RETURNING locality_id INTO loc;
    END IF;
    INSERT INTO street_types(name) VALUES(lower(trim(p_street_type)))
    ON CONFLICT(name) DO UPDATE SET name=excluded.name RETURNING street_type_id INTO st;
    INSERT INTO streets(locality_id,street_type_id,name) VALUES(loc,st,trim(p_street))
    ON CONFLICT(locality_id,street_type_id,name) DO UPDATE SET name=excluded.name RETURNING street_id INTO street;
    INSERT INTO addresses(street_id,house,apartment) VALUES(street,trim(p_house),nullif(trim(p_apartment),''))
    ON CONFLICT(street_id,house,apartment) DO UPDATE SET house=excluded.house RETURNING address_id INTO result;
    RETURN result;
END $$;


DROP VIEW v_client_orders;

DROP PROCEDURE create_order(integer,text,jsonb,integer);

ALTER TABLE users ADD COLUMN last_name text, ADD COLUMN first_name text, ADD COLUMN middle_name text, ADD COLUMN account_label text, ADD COLUMN address_id integer REFERENCES addresses;

ALTER TABLE orders ADD COLUMN delivery_address_id integer REFERENCES addresses;

ALTER TABLE payments DROP CONSTRAINT payments_method_check;

ALTER TABLE payments RENAME COLUMN method TO method_code;

ALTER TABLE payments ADD FOREIGN KEY (method_code) REFERENCES payment_methods(code);

UPDATE users SET account_label='Администратор системы' WHERE user_id=1 AND full_name='Администратор системы';

UPDATE users SET account_label='Менеджер по продажам' WHERE user_id=3 AND full_name='Менеджер по продажам';

UPDATE users SET last_name='Иванов', first_name='Иван', middle_name='Иванович' WHERE user_id=4 AND full_name='Иванов Иван Иванович';

UPDATE users SET last_name='Петрова', first_name='Анна', middle_name='Сергеевна' WHERE user_id=5 AND full_name='Петрова Анна Сергеевна';

UPDATE users SET account_label='Контент-менеджер' WHERE user_id=2 AND full_name='Контент-менеджер';

UPDATE users SET last_name='Павло', first_name='Павел', middle_name='Павлович' WHERE user_id=6 AND full_name='Павло Павел Павлович';

UPDATE users SET address_id=resolve_address('',NULL,NULL,'улица','Пушкина','Колотушкина',NULL) WHERE address='Ул. Пушкина, д. Колотушкина';

UPDATE orders SET delivery_address_id=resolve_address('',NULL,NULL,'улица','Пушкина','Колотушкина',NULL) WHERE delivery_address='Ул. Пушкина, д. Колотушкина';

UPDATE users SET address_id=resolve_address('','город','Оренбург','улица','Советская','25','12') WHERE address='г. Оренбург, ул. Советская, д. 25, кв. 12';

UPDATE orders SET delivery_address_id=resolve_address('','город','Оренбург','улица','Советская','25','12') WHERE delivery_address='г. Оренбург, ул. Советская, д. 25, кв. 12';

UPDATE users SET address_id=resolve_address('','город','Оренбург','улица','Ленинская','10','5') WHERE address='г. Оренбург, ул. Ленинская, д. 10, кв. 5';

UPDATE orders SET delivery_address_id=resolve_address('','город','Оренбург','улица','Ленинская','10','5') WHERE delivery_address='г. Оренбург, ул. Ленинская, д. 10, кв. 5';

DO $$ BEGIN
    IF EXISTS (SELECT FROM users WHERE account_label IS NULL AND (last_name IS NULL OR first_name IS NULL))
       OR EXISTS (SELECT FROM users WHERE nullif(btrim(address),'') IS NOT NULL AND address_id IS NULL)
       OR EXISTS (SELECT FROM orders WHERE delivery_address <> 'Самовывоз' AND delivery_address_id IS NULL)
    THEN RAISE EXCEPTION 'Обнаружены неразобранные ФИО или адреса. Перенос отменён.'; END IF;
    END $$;

ALTER TABLE users DROP COLUMN full_name, DROP COLUMN address, ADD CHECK ((account_label IS NULL AND nullif(btrim(last_name),'') IS NOT NULL AND nullif(btrim(first_name),'') IS NOT NULL) OR (nullif(btrim(account_label),'') IS NOT NULL AND last_name IS NULL AND first_name IS NULL AND middle_name IS NULL));

ALTER TABLE orders DROP COLUMN delivery_address;

CREATE VIEW address_labels AS
SELECT a.address_id, concat_ws(', ',nullif(l.region,''),lt.name || ' ' || l.name,
    st.name || ' ' || s.name,'д. ' || a.house,'кв. ' || a.apartment) AS label
FROM addresses a JOIN streets s USING(street_id) JOIN street_types st USING(street_type_id)
LEFT JOIN localities l USING(locality_id) LEFT JOIN locality_types lt USING(locality_type_id);

CREATE VIEW user_details AS
SELECT u.*, coalesce(u.account_label,concat_ws(' ',u.last_name,u.first_name,u.middle_name)) AS full_name, a.label AS address
FROM users u LEFT JOIN address_labels a ON a.address_id=u.address_id;
CREATE VIEW order_details AS
SELECT o.*, coalesce(a.label,'Самовывоз') AS delivery_address
FROM orders o LEFT JOIN address_labels a ON a.address_id=o.delivery_address_id;


CREATE PROCEDURE public.create_order(IN p_user_id integer, IN p_address_id integer, IN p_items jsonb, INOUT p_order_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
DECLARE it JSONB; v_price NUMERIC(10,2);
BEGIN
    IF jsonb_array_length(p_items) = 0 THEN RAISE EXCEPTION 'Корзина пуста'; END IF;
    INSERT INTO orders (user_id, delivery_address_id) VALUES (p_user_id, p_address_id)
    RETURNING order_id INTO p_order_id;
    FOR it IN SELECT * FROM jsonb_array_elements(p_items) LOOP
        SELECT price INTO v_price FROM products
        WHERE product_id = (it->>'product_id')::INT AND is_active = TRUE;
        IF v_price IS NULL THEN RAISE EXCEPTION 'Товар недоступен'; END IF;
        INSERT INTO order_items (order_id, product_id, quantity, unit_price)
        VALUES (p_order_id, (it->>'product_id')::INT, (it->>'quantity')::INT, v_price);
    END LOOP;
END; $$;

CREATE VIEW public.v_client_orders AS
 SELECT o.order_id,
    u.full_name,
    u.email,
    o.status,
    o.total_amount,
    o.created_at
   FROM (public.orders o
     JOIN public.user_details u ON ((u.user_id = o.user_id)));
COMMIT;
