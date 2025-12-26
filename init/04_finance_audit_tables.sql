-- Таблицы финансов и аудита (Finance & Audit)
-- airport.payment - Платежи
-- airport.baggage - Багаж
-- log.booking_audit - Аудит изменений бронирований
-- airport.exchange_rate - Курсы валют

-- ============================================
-- Таблица: airport.payment
-- ============================================
CREATE TABLE airport.payment (
    payment_id SERIAL PRIMARY KEY,
    booking_id INT UNIQUE NOT NULL REFERENCES airport.booking(booking_id) ON DELETE RESTRICT,
    payment_amount DECIMAL(10,2) NOT NULL CHECK (payment_amount >= 0),
    payment_method VARCHAR(50) NOT NULL CHECK (payment_method IN ('Credit Card', 'Cash', 'Bank Transfer', 'Other')),
    payment_status VARCHAR(20) NOT NULL DEFAULT 'Pending' CHECK (payment_status IN ('Pending', 'Completed', 'Failed', 'Refunded')),
    transaction_id VARCHAR(255) UNIQUE NULL,
    paid_at TIMESTAMPTZ NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE airport.payment IS 'Платежи';
COMMENT ON COLUMN airport.payment.payment_id IS 'Уникальный идентификатор платежа';
COMMENT ON COLUMN airport.payment.booking_id IS 'Идентификатор брони (один платеж на одну бронь)';
COMMENT ON COLUMN airport.payment.payment_amount IS 'Сумма платежа';
COMMENT ON COLUMN airport.payment.payment_method IS 'Способ оплаты';
COMMENT ON COLUMN airport.payment.payment_status IS 'Статус платежа';
COMMENT ON COLUMN airport.payment.transaction_id IS 'ID транзакции от платежного шлюза';
COMMENT ON COLUMN airport.payment.paid_at IS 'Дата и время оплаты';
COMMENT ON COLUMN airport.payment.created_at IS 'Дата создания записи о платеже';

-- ============================================
-- Таблица: airport.baggage
-- ============================================
CREATE TABLE airport.baggage (
    baggage_id SERIAL PRIMARY KEY,
    ticket_id INT NOT NULL REFERENCES airport.ticket(ticket_id) ON DELETE CASCADE,
    weight_kg DECIMAL(5,2) NOT NULL CHECK (weight_kg > 0),
    baggage_type VARCHAR(20) NOT NULL CHECK (baggage_type IN ('Checked', 'Carry-on')),
    fee DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (fee >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'Checked-in' CHECK (status IN ('Checked-in', 'Loaded', 'Delivered', 'Lost'))
);

COMMENT ON TABLE airport.baggage IS 'Багаж';
COMMENT ON COLUMN airport.baggage.baggage_id IS 'Уникальный идентификатор багажа';
COMMENT ON COLUMN airport.baggage.ticket_id IS 'Идентификатор билета';
COMMENT ON COLUMN airport.baggage.weight_kg IS 'Вес багажа в килограммах';
COMMENT ON COLUMN airport.baggage.baggage_type IS 'Тип багажа';
COMMENT ON COLUMN airport.baggage.fee IS 'Плата за багаж';
COMMENT ON COLUMN airport.baggage.status IS 'Статус багажа';

-- ============================================
-- Таблица: log.booking_audit
-- ============================================
CREATE TABLE log.booking_audit (
    audit_id BIGSERIAL PRIMARY KEY,
    booking_id INT NOT NULL,
    old_status VARCHAR(20) NULL,
    new_status VARCHAR(20) NOT NULL,
    changed_by VARCHAR(100) NOT NULL,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE log.booking_audit IS 'Аудит изменений бронирований';
COMMENT ON COLUMN log.booking_audit.audit_id IS 'Уникальный идентификатор записи аудита';
COMMENT ON COLUMN log.booking_audit.booking_id IS 'Идентификатор брони';
COMMENT ON COLUMN log.booking_audit.old_status IS 'Предыдущий статус';
COMMENT ON COLUMN log.booking_audit.new_status IS 'Новый статус';
COMMENT ON COLUMN log.booking_audit.changed_by IS 'Кто изменил (system или user:id)';
COMMENT ON COLUMN log.booking_audit.changed_at IS 'Время изменения';

-- ============================================
-- Таблица: airport.exchange_rate
-- ============================================
CREATE TABLE airport.exchange_rate (
    rate_id SERIAL PRIMARY KEY,
    base_currency CHAR(3) NOT NULL,
    target_currency CHAR(3) NOT NULL,
    rate DECIMAL(10,6) NOT NULL CHECK (rate > 0),
    valid_from DATE NOT NULL,
    valid_to DATE NULL,
    CONSTRAINT uk_exchange_rate UNIQUE (base_currency, target_currency, valid_from),
    CONSTRAINT chk_valid_dates CHECK (valid_to IS NULL OR valid_to >= valid_from)
);

COMMENT ON TABLE airport.exchange_rate IS 'Курсы валют (для мультивалютности)';
COMMENT ON COLUMN airport.exchange_rate.rate_id IS 'Уникальный идентификатор курса';
COMMENT ON COLUMN airport.exchange_rate.base_currency IS 'Базовая валюта (например, USD)';
COMMENT ON COLUMN airport.exchange_rate.target_currency IS 'Целевая валюта (например, RUB)';
COMMENT ON COLUMN airport.exchange_rate.rate IS 'Курс обмена';
COMMENT ON COLUMN airport.exchange_rate.valid_from IS 'Действителен с';
COMMENT ON COLUMN airport.exchange_rate.valid_to IS 'Действителен до (NULL означает текущий курс)';


