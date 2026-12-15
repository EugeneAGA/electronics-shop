BEGIN;
SET LOCAL search_path=public,pg_catalog;

CREATE SEQUENCE addresses_address_id_seq AS integer;

CREATE SEQUENCE categories_category_id_seq AS integer;

CREATE SEQUENCE localities_locality_id_seq AS integer;

CREATE SEQUENCE locality_types_locality_type_id_seq AS integer;

CREATE SEQUENCE manufacturers_manufacturer_id_seq AS integer;

CREATE SEQUENCE notifications_notification_id_seq AS integer;

CREATE SEQUENCE order_items_item_id_seq AS integer;

CREATE SEQUENCE orders_order_id_seq AS integer;

CREATE SEQUENCE payments_payment_id_seq AS integer;

CREATE SEQUENCE products_product_id_seq AS integer;

CREATE SEQUENCE stock_movements_movement_id_seq AS integer;

CREATE SEQUENCE street_types_street_type_id_seq AS integer;

CREATE SEQUENCE streets_street_id_seq AS integer;

CREATE SEQUENCE users_user_id_seq AS integer;

CREATE TABLE addresses (
    address_id integer DEFAULT nextval('addresses_address_id_seq'::regclass) NOT NULL,
    street_id integer NOT NULL,
    house text NOT NULL,
    apartment text
);

ALTER SEQUENCE addresses_address_id_seq OWNED BY addresses.address_id;

CREATE TABLE categories (
    category_id integer DEFAULT nextval('categories_category_id_seq'::regclass) NOT NULL,
    name character varying(100) NOT NULL,
    parent_id integer,
    description text
);

ALTER SEQUENCE categories_category_id_seq OWNED BY categories.category_id;

CREATE TABLE localities (
    locality_id integer DEFAULT nextval('localities_locality_id_seq'::regclass) NOT NULL,
    locality_type_id integer NOT NULL,
    region text DEFAULT ''::text NOT NULL,
    name text NOT NULL
);

ALTER SEQUENCE localities_locality_id_seq OWNED BY localities.locality_id;

CREATE TABLE locality_types (
    locality_type_id integer DEFAULT nextval('locality_types_locality_type_id_seq'::regclass) NOT NULL,
    name text NOT NULL
);

ALTER SEQUENCE locality_types_locality_type_id_seq OWNED BY locality_types.locality_type_id;

CREATE TABLE manufacturers (
    manufacturer_id integer DEFAULT nextval('manufacturers_manufacturer_id_seq'::regclass) NOT NULL,
    name character varying(100) NOT NULL,
    country character varying(50)
);

ALTER SEQUENCE manufacturers_manufacturer_id_seq OWNED BY manufacturers.manufacturer_id;

CREATE TABLE notifications (
    notification_id integer DEFAULT nextval('notifications_notification_id_seq'::regclass) NOT NULL,
    user_id integer NOT NULL,
    message text NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);

ALTER SEQUENCE notifications_notification_id_seq OWNED BY notifications.notification_id;

CREATE TABLE order_items (
    item_id integer DEFAULT nextval('order_items_item_id_seq'::regclass) NOT NULL,
    order_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity integer NOT NULL,
    unit_price numeric(10,2) NOT NULL
);

ALTER SEQUENCE order_items_item_id_seq OWNED BY order_items.item_id;

CREATE TABLE orders (
    order_id integer DEFAULT nextval('orders_order_id_seq'::regclass) NOT NULL,
    user_id integer NOT NULL,
    status character varying(20) DEFAULT 'new'::character varying NOT NULL,
    total_amount numeric(10,2) DEFAULT 0 NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    delivery_address_id integer
);

ALTER SEQUENCE orders_order_id_seq OWNED BY orders.order_id;

CREATE TABLE payment_methods (
    code character varying(20) NOT NULL,
    name text NOT NULL
);

CREATE TABLE payments (
    payment_id integer DEFAULT nextval('payments_payment_id_seq'::regclass) NOT NULL,
    order_id integer NOT NULL,
    amount numeric(10,2) NOT NULL,
    method_code character varying(20) DEFAULT 'card'::character varying NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    paid_at timestamp without time zone
);

ALTER SEQUENCE payments_payment_id_seq OWNED BY payments.payment_id;

CREATE TABLE products (
    product_id integer DEFAULT nextval('products_product_id_seq'::regclass) NOT NULL,
    article character varying(50) NOT NULL,
    name character varying(200) NOT NULL,
    description text,
    category_id integer NOT NULL,
    manufacturer_id integer,
    price numeric(10,2) NOT NULL,
    stock_qty integer DEFAULT 0 NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    is_active boolean DEFAULT true NOT NULL
);

ALTER SEQUENCE products_product_id_seq OWNED BY products.product_id;

CREATE TABLE stock_movements (
    movement_id integer DEFAULT nextval('stock_movements_movement_id_seq'::regclass) NOT NULL,
    product_id integer NOT NULL,
    qty_change integer NOT NULL,
    movement_type character varying(20) NOT NULL,
    note text,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);

ALTER SEQUENCE stock_movements_movement_id_seq OWNED BY stock_movements.movement_id;

CREATE TABLE street_types (
    street_type_id integer DEFAULT nextval('street_types_street_type_id_seq'::regclass) NOT NULL,
    name text NOT NULL
);

ALTER SEQUENCE street_types_street_type_id_seq OWNED BY street_types.street_type_id;

CREATE TABLE streets (
    street_id integer DEFAULT nextval('streets_street_id_seq'::regclass) NOT NULL,
    locality_id integer,
    street_type_id integer NOT NULL,
    name text NOT NULL
);

ALTER SEQUENCE streets_street_id_seq OWNED BY streets.street_id;

CREATE TABLE users (
    user_id integer DEFAULT nextval('users_user_id_seq'::regclass) NOT NULL,
    email character varying(100) NOT NULL,
    password_hash character varying(255) NOT NULL,
    phone character varying(20),
    role character varying(20) DEFAULT 'client'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    last_name text,
    first_name text,
    middle_name text,
    account_label text,
    address_id integer
);

ALTER SEQUENCE users_user_id_seq OWNED BY users.user_id;

INSERT INTO addresses (address_id,street_id,house,apartment) VALUES
('1','1','Колотушкина',NULL),
('2','2','25','12'),
('5','5','10','5');

INSERT INTO categories (category_id,name,parent_id,description) VALUES
('1','Электроника',NULL,'Корневая категория'),
('2','Смартфоны','1','Мобильные телефоны'),
('3','Ноутбуки','1','Ноутбуки и ультрабуки'),
('4','Наушники','1','Наушники и аудиотехника'),
('5','Комплектующие','1','Комплектующие для ПК');

INSERT INTO localities (locality_id,locality_type_id,region,name) VALUES
('1','1','','Оренбург');

INSERT INTO locality_types (locality_type_id,name) VALUES
('1','город');

INSERT INTO manufacturers (manufacturer_id,name,country) VALUES
('1','Apple','США'),
('2','Samsung','Южная Корея'),
('3','Xiaomi','Китай'),
('4','ASUS','Тайвань'),
('5','Lenovo','Китай'),
('6','Sony','Япония');

INSERT INTO notifications (notification_id,user_id,message,is_read,created_at) VALUES
('1','4','Заказ №6 создан и ожидает оплаты.','true','2026-11-12 21:37:05.774707'),
('10','5','Заказ №4 отгружен и передан в доставку.','false','2026-11-12 21:48:06.963216'),
('11','5','Заказ №2 отменён.','false','2026-11-12 21:48:14.604048'),
('12','5','Заказ №4 доставлен. Спасибо за покупку!','false','2026-11-12 21:49:39.91979'),
('13','4','Заказ №9 создан и ожидает оплаты.','false','2026-11-18 10:15:12.669907'),
('14','4','Оплата заказа №9 подтверждена.','false','2026-11-18 10:15:15.686466'),
('15','4','Заказ №9 отгружен и передан в доставку.','false','2026-11-18 10:18:50.397479'),
('16','4','Заказ №9 доставлен. Спасибо за покупку!','false','2026-11-18 10:18:57.336736'),
('17','4','Заказ №10 создан и ожидает оплаты.','false','2026-11-29 02:03:17.021403'),
('2','4','Заказ №3 отменён.','true','2026-11-12 21:37:31.951135'),
('3','4','Оплата заказа №6 подтверждена.','true','2026-11-12 21:37:40.779207'),
('4','4','Заказ №7 создан и ожидает оплаты.','true','2026-11-12 21:43:32.133182'),
('5','4','Оплата заказа №7 подтверждена.','true','2026-11-12 21:43:38.878264'),
('6','4','Заказ №7 отменён.','true','2026-11-12 21:44:09.609778'),
('7','4','Заказ №6 отменён.','true','2026-11-12 21:44:16.625878'),
('8','4','Заказ №8 создан и ожидает оплаты.','false','2026-11-12 21:47:09.06348'),
('9','4','Заказ №8 отменён.','false','2026-11-12 21:47:53.673521');

INSERT INTO order_items (item_id,order_id,product_id,quantity,unit_price) VALUES
('1','1','1','1','79990.00'),
('10','8','7','1','24990.00'),
('11','9','7','1','24990.00'),
('12','10','7','1','24990.00'),
('2','1','7','1','24990.00'),
('3','2','8','1','34990.00'),
('4','3','7','1','24990.00'),
('5','4','12','2','3990.00'),
('7','6','1','1','79990.00'),
('8','6','6','1','39990.00'),
('9','7','7','1','24990.00');

INSERT INTO orders (order_id,user_id,status,total_amount,created_at,delivery_address_id) VALUES
('1','4','delivered','104980.00','2026-11-12 20:15:30.314043','5'),
('10','4','new','24990.00','2026-11-29 02:03:17.021403','5'),
('2','5','cancelled','34990.00','2026-11-12 20:15:30.314043','2'),
('3','4','cancelled','24990.00','2026-11-12 20:15:30.314043','5'),
('4','5','delivered','7980.00','2026-11-12 20:30:00.45784','2'),
('6','4','cancelled','119980.00','2026-11-12 21:37:05.774707','5'),
('7','4','cancelled','24990.00','2026-11-12 21:43:32.133182','5'),
('8','4','cancelled','24990.00','2026-11-12 21:47:09.06348','5'),
('9','4','delivered','24990.00','2026-11-18 10:15:12.669907','5');

INSERT INTO payment_methods (code,name) VALUES
('card','Карта'),
('cash','Наличные'),
('online','Онлайн');

INSERT INTO payments (payment_id,order_id,amount,method_code,status,paid_at) VALUES
('1','1','104980.00','card','completed','2026-11-02 20:15:30.314043'),
('2','2','34990.00','online','completed','2026-11-10 20:15:30.314043'),
('3','3','24990.00','card','pending',NULL),
('4','4','7980.00','card','completed',NULL),
('5','6','119980.00','card','completed','2026-11-12 21:37:40.779207'),
('6','7','24990.00','card','completed','2026-11-12 21:43:38.878264'),
('7','8','24990.00','cash','pending',NULL),
('8','9','24990.00','card','completed','2026-11-18 10:15:15.686466'),
('9','10','24990.00','card','pending',NULL);

INSERT INTO products (product_id,article,name,description,category_id,manufacturer_id,price,stock_qty,created_at,is_active) VALUES
('1','AP-IP15-128','iPhone 15 128GB','Смартфон, 6.1", 128 ГБ','2','1','79990.00','35','2026-11-12 20:15:30.314043','true'),
('10','AS-RTX4060','ASUS RTX 4060 8GB','Видеокарта, 8 ГБ GDDR6','5','4','38990.00','5','2026-11-12 20:15:30.314043','false'),
('11','LN-SSD1TB','Lenovo SSD 1TB','Твердотельный накопитель NVMe','5','5','8990.00','18','2026-11-12 20:15:30.314043','true'),
('12','XM-BAND8','Xiaomi Smart Band 8','Фитнес-браслет','4','3','4990.00','38','2026-11-12 20:15:30.314043','true'),
('2','AP-IP15P-256','iPhone 15 Pro 256GB','Смартфон, 6.1", 256 ГБ','2','1','109990.00','18','2026-11-12 20:15:30.314043','true'),
('3','SM-S24-256','Samsung Galaxy S24 256GB','Смартфон, 6.2", 256 ГБ','2','2','74990.00','22','2026-11-12 20:15:30.314043','true'),
('4','XM-RN13-256','Xiaomi Redmi Note 13 256GB','Смартфон, 6.67", 256 ГБ','2','3','24990.00','30','2026-11-12 20:15:30.314043','true'),
('5','AS-VB15','ASUS Vivobook 15','Ноутбук, 15.6", Ryzen 5, 16 ГБ, 512 ГБ','3','4','54990.00','20','2026-11-12 20:15:30.314043','true'),
('6','LN-IP3','Lenovo IdeaPad 3','Ноутбук, 15.6", Core i3, 8 ГБ, 256 ГБ','3','5','39990.00','37','2026-11-12 20:15:30.314043','true'),
('7','AP-APP2','Apple AirPods Pro 2','Беспроводные наушники с ANC','4','1','24990.00','19','2026-11-12 20:15:30.314043','true'),
('8','SN-WH1000','Sony WH-1000XM5','Полноразмерные наушники с ANC','4','6','34990.00','20','2026-11-12 20:15:30.314043','true'),
('9','SM-BUDS2','Samsung Galaxy Buds2','Беспроводные наушники-вкладыши','4','2','9990.00','25','2026-11-12 20:15:30.314043','true');

INSERT INTO stock_movements (movement_id,product_id,qty_change,movement_type,note,created_at) VALUES
('1','1','20','receipt','Первичное поступление партии','2026-11-12 20:15:30.314043'),
('10','1','1','adjustment','Возврат: отмена заказа 6','2026-11-12 21:44:16.625878'),
('11','6','1','adjustment','Возврат: отмена заказа 6','2026-11-12 21:44:16.625878'),
('12','8','1','adjustment','Возврат: отмена заказа 2','2026-11-12 21:48:14.604048'),
('13','6','10','receipt','Поступление от поставщика','2026-11-12 21:57:15.214981'),
('14','2','10','receipt','Поступление от поставщика','2026-11-12 21:57:16.868654'),
('15','8','10','receipt','Поступление от поставщика','2026-11-12 21:57:19.575072'),
('16','5','10','receipt','Поступление от поставщика','2026-11-12 21:57:23.550566'),
('17','3','10','receipt','Поступление от поставщика','2026-11-12 21:57:24.182991'),
('18','1','10','receipt','Поступление от поставщика','2026-11-12 21:57:24.686984'),
('19','1','10','receipt','Поступление от поставщика','2026-11-12 21:57:24.865552'),
('2','1','-5','shipment','Продажи за период','2026-11-12 20:15:30.314043'),
('20','6','10','receipt','Поступление от поставщика','2026-11-17 00:04:31.611932'),
('21','7','-1','shipment','Отгрузка по заказу 9','2026-11-18 10:15:15.686466'),
('22','6','10','receipt','Поступление от поставщика','2026-11-18 10:16:59.093783'),
('3','8','10','receipt','Поступление от поставщика','2026-11-12 20:15:30.314043'),
('4','8','-1','shipment','Отгрузка по заказу №2','2026-11-12 20:15:30.314043'),
('5','12','-2','shipment','Отгрузка по заказу 4','2026-11-12 20:30:46.563133'),
('6','1','-1','shipment','Отгрузка по заказу 6','2026-11-12 21:37:40.779207'),
('7','6','-1','shipment','Отгрузка по заказу 6','2026-11-12 21:37:40.779207'),
('8','7','-1','shipment','Отгрузка по заказу 7','2026-11-12 21:43:38.878264'),
('9','7','1','adjustment','Возврат: отмена заказа 7','2026-11-12 21:44:09.609778');

INSERT INTO street_types (street_type_id,name) VALUES
('1','улица');

INSERT INTO streets (street_id,locality_id,street_type_id,name) VALUES
('1',NULL,'1','Пушкина'),
('2','1','1','Советская'),
('5','1','1','Ленинская');

INSERT INTO users (user_id,email,password_hash,phone,role,created_at,last_name,first_name,middle_name,account_label,address_id) VALUES
('1','admin@shop.ru','scrypt:32768:8:1$qI7XODZ7hBVqccv1$45a3e44ae42eb0bfd2d9303332dbdf1bb85ebda0d7e60200ccfd7acebb9a27db94bc871b69c98b32a8808ec88123b140d4c098fe94de163c1836bc36f6aebe6a','+79000000001','admin','2026-11-12 20:15:30.314043',NULL,NULL,NULL,'Администратор системы',NULL),
('2','content@shop.ru','scrypt:32768:8:1$qI7XODZ7hBVqccv1$45a3e44ae42eb0bfd2d9303332dbdf1bb85ebda0d7e60200ccfd7acebb9a27db94bc871b69c98b32a8808ec88123b140d4c098fe94de163c1836bc36f6aebe6a','+79000000002','content_manager','2026-11-12 20:15:30.314043',NULL,NULL,NULL,'Контент-менеджер',NULL),
('3','sales@shop.ru','scrypt:32768:8:1$qI7XODZ7hBVqccv1$45a3e44ae42eb0bfd2d9303332dbdf1bb85ebda0d7e60200ccfd7acebb9a27db94bc871b69c98b32a8808ec88123b140d4c098fe94de163c1836bc36f6aebe6a','+79000000003','sales_manager','2026-11-12 20:15:30.314043',NULL,NULL,NULL,'Менеджер по продажам',NULL),
('4','ivanov@mail.ru','scrypt:32768:8:1$qI7XODZ7hBVqccv1$45a3e44ae42eb0bfd2d9303332dbdf1bb85ebda0d7e60200ccfd7acebb9a27db94bc871b69c98b32a8808ec88123b140d4c098fe94de163c1836bc36f6aebe6a','+79001112233','client','2026-11-12 20:15:30.314043','Иванов','Иван','Иванович',NULL,'5'),
('5','petrova@mail.ru','scrypt:32768:8:1$qI7XODZ7hBVqccv1$45a3e44ae42eb0bfd2d9303332dbdf1bb85ebda0d7e60200ccfd7acebb9a27db94bc871b69c98b32a8808ec88123b140d4c098fe94de163c1836bc36f6aebe6a','+79002223344','client','2026-11-12 20:15:30.314043','Петрова','Анна','Сергеевна',NULL,'2'),
('6','pavlov@mail.ru','scrypt:32768:8:1$gCil57ug3nxhu9my$a4dbab543f5ecfc7348dd04ee57169a065424601c8fd3d880c3cb88b708a92625af07650eff4d485f896641afb02daa2ea36adeee51b03a0edc4ad08aa2899a9','+77777777777','client','2026-11-18 10:13:10.480609','Павло','Павел','Павлович',NULL,'1');

SELECT setval('addresses_address_id_seq',12,true);

SELECT setval('categories_category_id_seq',5,true);

SELECT setval('localities_locality_id_seq',11,true);

SELECT setval('locality_types_locality_type_id_seq',11,true);

SELECT setval('manufacturers_manufacturer_id_seq',6,true);

SELECT setval('notifications_notification_id_seq',17,true);

SELECT setval('order_items_item_id_seq',12,true);

SELECT setval('orders_order_id_seq',10,true);

SELECT setval('payments_payment_id_seq',9,true);

SELECT setval('products_product_id_seq',12,true);

SELECT setval('stock_movements_movement_id_seq',22,true);

SELECT setval('street_types_street_type_id_seq',12,true);

SELECT setval('streets_street_id_seq',12,true);

SELECT setval('users_user_id_seq',6,true);

ALTER TABLE addresses ADD CONSTRAINT addresses_house_check CHECK ((btrim(house) <> ''::text));

ALTER TABLE addresses ADD CONSTRAINT addresses_pkey PRIMARY KEY (address_id);

ALTER TABLE addresses ADD CONSTRAINT addresses_street_id_house_apartment_key UNIQUE NULLS NOT DISTINCT (street_id, house, apartment);

ALTER TABLE categories ADD CONSTRAINT categories_name_key UNIQUE (name);

ALTER TABLE categories ADD CONSTRAINT categories_pkey PRIMARY KEY (category_id);

ALTER TABLE localities ADD CONSTRAINT localities_name_check CHECK ((btrim(name) <> ''::text));

ALTER TABLE localities ADD CONSTRAINT localities_pkey PRIMARY KEY (locality_id);

ALTER TABLE localities ADD CONSTRAINT localities_region_locality_type_id_name_key UNIQUE (region, locality_type_id, name);

ALTER TABLE locality_types ADD CONSTRAINT locality_types_name_check CHECK ((btrim(name) <> ''::text));

ALTER TABLE locality_types ADD CONSTRAINT locality_types_name_key UNIQUE (name);

ALTER TABLE locality_types ADD CONSTRAINT locality_types_pkey PRIMARY KEY (locality_type_id);

ALTER TABLE manufacturers ADD CONSTRAINT manufacturers_name_key UNIQUE (name);

ALTER TABLE manufacturers ADD CONSTRAINT manufacturers_pkey PRIMARY KEY (manufacturer_id);

ALTER TABLE notifications ADD CONSTRAINT notifications_pkey PRIMARY KEY (notification_id);

ALTER TABLE order_items ADD CONSTRAINT order_items_pkey PRIMARY KEY (item_id);

ALTER TABLE order_items ADD CONSTRAINT order_items_quantity_check CHECK ((quantity > 0));

ALTER TABLE order_items ADD CONSTRAINT order_items_unit_price_check CHECK ((unit_price > (0)::numeric));

ALTER TABLE orders ADD CONSTRAINT orders_pkey PRIMARY KEY (order_id);

ALTER TABLE orders ADD CONSTRAINT orders_status_check CHECK (((status)::text = ANY (ARRAY[('new'::character varying)::text, ('processing'::character varying)::text, ('paid'::character varying)::text, ('shipped'::character varying)::text, ('delivered'::character varying)::text, ('cancelled'::character varying)::text])));

ALTER TABLE orders ADD CONSTRAINT orders_total_amount_check CHECK ((total_amount >= (0)::numeric));

ALTER TABLE payment_methods ADD CONSTRAINT payment_methods_name_key UNIQUE (name);

ALTER TABLE payment_methods ADD CONSTRAINT payment_methods_pkey PRIMARY KEY (code);

ALTER TABLE payments ADD CONSTRAINT payments_amount_check CHECK ((amount > (0)::numeric));

ALTER TABLE payments ADD CONSTRAINT payments_pkey PRIMARY KEY (payment_id);

ALTER TABLE payments ADD CONSTRAINT payments_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('completed'::character varying)::text, ('failed'::character varying)::text])));

ALTER TABLE products ADD CONSTRAINT products_article_key UNIQUE (article);

ALTER TABLE products ADD CONSTRAINT products_pkey PRIMARY KEY (product_id);

ALTER TABLE products ADD CONSTRAINT products_price_check CHECK ((price > (0)::numeric));

ALTER TABLE products ADD CONSTRAINT products_stock_qty_check CHECK ((stock_qty >= 0));

ALTER TABLE stock_movements ADD CONSTRAINT stock_movements_movement_type_check CHECK (((movement_type)::text = ANY (ARRAY[('receipt'::character varying)::text, ('shipment'::character varying)::text, ('adjustment'::character varying)::text])));

ALTER TABLE stock_movements ADD CONSTRAINT stock_movements_pkey PRIMARY KEY (movement_id);

ALTER TABLE stock_movements ADD CONSTRAINT stock_movements_qty_change_check CHECK ((qty_change <> 0));

ALTER TABLE street_types ADD CONSTRAINT street_types_name_check CHECK ((btrim(name) <> ''::text));

ALTER TABLE street_types ADD CONSTRAINT street_types_name_key UNIQUE (name);

ALTER TABLE street_types ADD CONSTRAINT street_types_pkey PRIMARY KEY (street_type_id);

ALTER TABLE streets ADD CONSTRAINT streets_locality_id_street_type_id_name_key UNIQUE NULLS NOT DISTINCT (locality_id, street_type_id, name);

ALTER TABLE streets ADD CONSTRAINT streets_name_check CHECK ((btrim(name) <> ''::text));

ALTER TABLE streets ADD CONSTRAINT streets_pkey PRIMARY KEY (street_id);

ALTER TABLE users ADD CONSTRAINT users_check CHECK ((((account_label IS NULL) AND (NULLIF(btrim(last_name), ''::text) IS NOT NULL) AND (NULLIF(btrim(first_name), ''::text) IS NOT NULL)) OR ((NULLIF(btrim(account_label), ''::text) IS NOT NULL) AND (last_name IS NULL) AND (first_name IS NULL) AND (middle_name IS NULL))));

ALTER TABLE users ADD CONSTRAINT users_email_key UNIQUE (email);

ALTER TABLE users ADD CONSTRAINT users_pkey PRIMARY KEY (user_id);

ALTER TABLE users ADD CONSTRAINT users_role_check CHECK (((role)::text = ANY (ARRAY[('client'::character varying)::text, ('content_manager'::character varying)::text, ('sales_manager'::character varying)::text, ('admin'::character varying)::text])));

ALTER TABLE addresses ADD CONSTRAINT addresses_street_id_fkey FOREIGN KEY (street_id) REFERENCES streets(street_id);

ALTER TABLE categories ADD CONSTRAINT categories_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES categories(category_id) ON DELETE SET NULL;

ALTER TABLE localities ADD CONSTRAINT localities_locality_type_id_fkey FOREIGN KEY (locality_type_id) REFERENCES locality_types(locality_type_id);

ALTER TABLE notifications ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE;

ALTER TABLE order_items ADD CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE;

ALTER TABLE order_items ADD CONSTRAINT order_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(product_id);

ALTER TABLE orders ADD CONSTRAINT orders_delivery_address_id_fkey FOREIGN KEY (delivery_address_id) REFERENCES addresses(address_id);

ALTER TABLE orders ADD CONSTRAINT orders_user_id_fkey FOREIGN KEY (user_id) REFERENCES users(user_id);

ALTER TABLE payments ADD CONSTRAINT payments_method_code_fkey FOREIGN KEY (method_code) REFERENCES payment_methods(code);

ALTER TABLE payments ADD CONSTRAINT payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES orders(order_id);

ALTER TABLE products ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES categories(category_id);

ALTER TABLE products ADD CONSTRAINT products_manufacturer_id_fkey FOREIGN KEY (manufacturer_id) REFERENCES manufacturers(manufacturer_id);

ALTER TABLE stock_movements ADD CONSTRAINT stock_movements_product_id_fkey FOREIGN KEY (product_id) REFERENCES products(product_id);

ALTER TABLE streets ADD CONSTRAINT streets_locality_id_fkey FOREIGN KEY (locality_id) REFERENCES localities(locality_id);

ALTER TABLE streets ADD CONSTRAINT streets_street_type_id_fkey FOREIGN KEY (street_type_id) REFERENCES street_types(street_type_id);

ALTER TABLE users ADD CONSTRAINT users_address_id_fkey FOREIGN KEY (address_id) REFERENCES addresses(address_id);

CREATE INDEX idx_order_items_order ON public.order_items USING btree (order_id);

CREATE INDEX idx_payments_order ON public.payments USING btree (order_id);

CREATE INDEX idx_notifications_user ON public.notifications USING btree (user_id, is_read);

CREATE INDEX idx_products_category ON public.products USING btree (category_id);

CREATE INDEX idx_orders_user ON public.orders USING btree (user_id);

CREATE OR REPLACE PROCEDURE public.add_stock(IN p_product_id integer, IN p_qty integer, IN p_note text DEFAULT NULL::text)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
    IF p_qty <= 0 THEN RAISE EXCEPTION 'Количество должно быть положительным'; END IF;
    UPDATE products SET stock_qty = stock_qty + p_qty WHERE product_id = p_product_id;
    INSERT INTO stock_movements (product_id, qty_change, movement_type, note)
    VALUES (p_product_id, p_qty, 'receipt', COALESCE(p_note, 'Поступление от поставщика'));
END; $procedure$
;

CREATE OR REPLACE PROCEDURE public.create_order(IN p_user_id integer, IN p_address_id integer, IN p_items jsonb, INOUT p_order_id integer DEFAULT NULL::integer)
 LANGUAGE plpgsql
AS $procedure$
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
END; $procedure$
;

CREATE OR REPLACE FUNCTION public.fn_check_stock()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE v_stock INT;
BEGIN
    SELECT stock_qty INTO v_stock FROM products WHERE product_id = NEW.product_id;
    IF v_stock < NEW.quantity THEN
        RAISE EXCEPTION 'Недостаточно товара id=%: на складе %, запрошено %', NEW.product_id, v_stock, NEW.quantity;
    END IF;
    RETURN NEW;
END; $function$
;

CREATE OR REPLACE FUNCTION public.fn_notify_order()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE msg TEXT;
BEGIN
    IF TG_OP = 'INSERT' THEN
        msg := 'Заказ №' || NEW.order_id || ' создан и ожидает оплаты.';
    ELSIF NEW.status IS DISTINCT FROM OLD.status THEN
        msg := CASE NEW.status
            WHEN 'processing' THEN 'Заказ №' || NEW.order_id || ' принят в обработку.'
            WHEN 'paid'       THEN 'Оплата заказа №' || NEW.order_id || ' подтверждена.'
            WHEN 'shipped'    THEN 'Заказ №' || NEW.order_id || ' отгружен и передан в доставку.'
            WHEN 'delivered'  THEN 'Заказ №' || NEW.order_id || ' доставлен. Спасибо за покупку!'
            WHEN 'cancelled'  THEN 'Заказ №' || NEW.order_id || ' отменён.'
            ELSE NULL END;
    END IF;
    IF msg IS NOT NULL THEN
        INSERT INTO notifications (user_id, message) VALUES (NEW.user_id, msg);
    END IF;
    RETURN NEW;
END; $function$
;

CREATE OR REPLACE FUNCTION public.fn_order_status_stock()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE r RECORD;
BEGIN
    IF NEW.status = 'paid' AND OLD.status IS DISTINCT FROM 'paid' THEN
        FOR r IN SELECT product_id, quantity FROM order_items WHERE order_id = NEW.order_id LOOP
            UPDATE products SET stock_qty = stock_qty - r.quantity
            WHERE product_id = r.product_id AND stock_qty >= r.quantity;
            IF NOT FOUND THEN RAISE EXCEPTION 'Недостаточно товара id=% на момент оплаты', r.product_id; END IF;
            INSERT INTO stock_movements (product_id, qty_change, movement_type, note)
            VALUES (r.product_id, -r.quantity, 'shipment', 'Отгрузка по заказу ' || NEW.order_id);
        END LOOP;
    ELSIF NEW.status = 'cancelled' AND OLD.status = 'paid' THEN
        FOR r IN SELECT product_id, quantity FROM order_items WHERE order_id = NEW.order_id LOOP
            UPDATE products SET stock_qty = stock_qty + r.quantity WHERE product_id = r.product_id;
            INSERT INTO stock_movements (product_id, qty_change, movement_type, note)
            VALUES (r.product_id, r.quantity, 'adjustment', 'Возврат: отмена заказа ' || NEW.order_id);
        END LOOP;
    END IF;
    RETURN NEW;
END; $function$
;

CREATE OR REPLACE FUNCTION public.fn_payment_completed()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.status = 'completed' AND (TG_OP = 'INSERT' OR OLD.status IS DISTINCT FROM 'completed') THEN
        UPDATE orders SET status = 'paid' WHERE order_id = NEW.order_id AND status IN ('new','processing');
    END IF;
    RETURN NEW;
END; $function$
;

CREATE OR REPLACE FUNCTION public.fn_recalc_order_total()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF TG_OP = 'DELETE' THEN
        UPDATE orders SET total_amount = COALESCE((SELECT SUM(quantity*unit_price)
            FROM order_items WHERE order_id = OLD.order_id),0) WHERE order_id = OLD.order_id;
        RETURN OLD;
    ELSE
        UPDATE orders SET total_amount = COALESCE((SELECT SUM(quantity*unit_price)
            FROM order_items WHERE order_id = NEW.order_id),0) WHERE order_id = NEW.order_id;
        RETURN NEW;
    END IF;
END; $function$
;

CREATE OR REPLACE FUNCTION public.resolve_address(p_region text, p_locality_type text, p_locality text, p_street_type text, p_street text, p_house text, p_apartment text)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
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
END $function$
;

CREATE OR REPLACE FUNCTION public.sales_report(p_from date, p_to date)
 RETURNS TABLE(product_name character varying, sold_qty bigint, revenue numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    SELECT p.name, SUM(oi.quantity), SUM(oi.quantity*oi.unit_price)
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    JOIN products p ON p.product_id = oi.product_id
    WHERE o.status IN ('paid','shipped','delivered') AND o.created_at::date BETWEEN p_from AND p_to
    GROUP BY p.name ORDER BY revenue DESC;
END; $function$
;

CREATE VIEW address_labels AS  SELECT a.address_id,
    concat_ws(', '::text, NULLIF(l.region, ''::text), (lt.name || ' '::text) || l.name, (st.name || ' '::text) || s.name, 'д. '::text || a.house, 'кв. '::text || a.apartment) AS label
   FROM addresses a
     JOIN streets s USING (street_id)
     JOIN street_types st USING (street_type_id)
     LEFT JOIN localities l USING (locality_id)
     LEFT JOIN locality_types lt USING (locality_type_id);

CREATE VIEW user_details AS  SELECT u.user_id,
    u.email,
    u.password_hash,
    u.phone,
    u.role,
    u.created_at,
    u.last_name,
    u.first_name,
    u.middle_name,
    u.account_label,
    u.address_id,
    COALESCE(u.account_label, concat_ws(' '::text, u.last_name, u.first_name, u.middle_name)) AS full_name,
    a.label AS address
   FROM users u
     LEFT JOIN address_labels a ON a.address_id = u.address_id;

CREATE VIEW order_details AS  SELECT o.order_id,
    o.user_id,
    o.status,
    o.total_amount,
    o.created_at,
    o.delivery_address_id,
    COALESCE(a.label, 'Самовывоз'::text) AS delivery_address
   FROM orders o
     LEFT JOIN address_labels a ON a.address_id = o.delivery_address_id;

CREATE VIEW v_client_orders AS  SELECT o.order_id,
    u.full_name,
    u.email,
    o.status,
    o.total_amount,
    o.created_at
   FROM orders o
     JOIN user_details u ON u.user_id = o.user_id;

CREATE VIEW v_low_stock AS  SELECT product_id,
    article,
    name,
    stock_qty
   FROM products
  WHERE stock_qty < 10 AND is_active = true
  ORDER BY stock_qty;

CREATE VIEW v_top_products AS  SELECT p.product_id,
    p.name,
    COALESCE(sum(oi.quantity), 0::bigint) AS sold_qty,
    COALESCE(sum(oi.quantity::numeric * oi.unit_price), 0::numeric) AS revenue
   FROM products p
     LEFT JOIN (order_items oi
     JOIN orders o ON o.order_id = oi.order_id AND (o.status::text = ANY (ARRAY['paid'::character varying::text, 'shipped'::character varying::text, 'delivered'::character varying::text]))) ON oi.product_id = p.product_id
  GROUP BY p.product_id, p.name
  ORDER BY (COALESCE(sum(oi.quantity), 0::bigint)) DESC;

CREATE TRIGGER trg_check_stock BEFORE INSERT ON public.order_items FOR EACH ROW EXECUTE FUNCTION fn_check_stock();

CREATE TRIGGER trg_recalc_order_total AFTER INSERT OR DELETE OR UPDATE ON public.order_items FOR EACH ROW EXECUTE FUNCTION fn_recalc_order_total();

CREATE TRIGGER trg_notify_order AFTER INSERT OR UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION fn_notify_order();

CREATE TRIGGER trg_order_status_stock AFTER UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION fn_order_status_stock();

CREATE TRIGGER trg_payment_completed AFTER INSERT OR UPDATE ON public.payments FOR EACH ROW EXECUTE FUNCTION fn_payment_completed();
COMMIT;
