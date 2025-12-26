-- Таблицы бронирования и пассажиров (Booking & Passengers)
-- airport.passenger - Пассажиры
-- airport.booking - Брони (корзина/заказ)
-- airport.ticket - Билеты (продукты в рамках брони)

-- ============================================
-- Таблица: airport.passenger
-- ============================================
CREATE TABLE airport.passenger (
    passenger_id SERIAL PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    passport_number VARCHAR(50) UNIQUE NOT NULL,
    passport_country VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE airport.passenger IS 'Пассажиры';
COMMENT ON COLUMN airport.passenger.passenger_id IS 'Уникальный идентификатор пассажира';
COMMENT ON COLUMN airport.passenger.first_name IS 'Имя';
COMMENT ON COLUMN airport.passenger.last_name IS 'Фамилия';
COMMENT ON COLUMN airport.passenger.email IS 'Email адрес (уникальный)';
COMMENT ON COLUMN airport.passenger.phone IS 'Телефон';
COMMENT ON COLUMN airport.passenger.passport_number IS 'Номер паспорта (уникальный)';
COMMENT ON COLUMN airport.passenger.passport_country IS 'Страна выдачи паспорта';
COMMENT ON COLUMN airport.passenger.date_of_birth IS 'Дата рождения';

-- ============================================
-- Таблица: airport.booking
-- ============================================
CREATE TABLE airport.booking (
    booking_id SERIAL PRIMARY KEY,
    booking_ref UUID UNIQUE NOT NULL DEFAULT gen_random_uuid(),
    passenger_id INT NOT NULL REFERENCES airport.passenger(passenger_id) ON DELETE RESTRICT,
    booking_status VARCHAR(20) NOT NULL DEFAULT 'Pending' CHECK (booking_status IN ('Pending', 'Confirmed', 'Cancelled', 'Expired')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    total_amount DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    agent_id INT NULL
);

COMMENT ON TABLE airport.booking IS 'Брони (корзина/заказ)';
COMMENT ON COLUMN airport.booking.booking_id IS 'Уникальный идентификатор брони';
COMMENT ON COLUMN airport.booking.booking_ref IS 'Ссылка на бронь (UUID) для общения с клиентом';
COMMENT ON COLUMN airport.booking.passenger_id IS 'Идентификатор пассажира';
COMMENT ON COLUMN airport.booking.booking_status IS 'Статус брони';
COMMENT ON COLUMN airport.booking.created_at IS 'Дата создания брони';
COMMENT ON COLUMN airport.booking.total_amount IS 'Общая сумма брони (вычисляется триггером)';
COMMENT ON COLUMN airport.booking.agent_id IS 'ID агента, если бронь через агента';

-- ============================================
-- Таблица: airport.ticket
-- ============================================
CREATE TABLE airport.ticket (
    ticket_id SERIAL PRIMARY KEY,
    ticket_number UUID UNIQUE NOT NULL DEFAULT gen_random_uuid(),
    booking_id INT NOT NULL REFERENCES airport.booking(booking_id) ON DELETE CASCADE,
    flight_id INT NOT NULL REFERENCES airport.flight(flight_id) ON DELETE RESTRICT,
    passenger_id INT NOT NULL REFERENCES airport.passenger(passenger_id) ON DELETE RESTRICT,
    seat_id INT NULL REFERENCES airport.seat(seat_id) ON DELETE SET NULL,
    fare_conditions VARCHAR(20) NOT NULL CHECK (fare_conditions IN ('Economy', 'Business', 'First')),
    amount DECIMAL(10,2) NOT NULL CHECK (amount >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'Issued' CHECK (status IN ('Issued', 'Boarded', 'No-show', 'Refunded')),
    checkin_status BOOLEAN NOT NULL DEFAULT FALSE,
    boarding_time TIMESTAMPTZ NULL,
    CONSTRAINT uk_ticket_flight_seat UNIQUE (flight_id, seat_id) DEFERRABLE INITIALLY DEFERRED
);

COMMENT ON TABLE airport.ticket IS 'Билеты (продукты в рамках брони)';
COMMENT ON COLUMN airport.ticket.ticket_id IS 'Уникальный идентификатор билета';
COMMENT ON COLUMN airport.ticket.ticket_number IS 'Номер билета (UUID)';
COMMENT ON COLUMN airport.ticket.booking_id IS 'Идентификатор брони';
COMMENT ON COLUMN airport.ticket.flight_id IS 'Идентификатор рейса';
COMMENT ON COLUMN airport.ticket.passenger_id IS 'Идентификатор пассажира (денормализация для скорости)';
COMMENT ON COLUMN airport.ticket.seat_id IS 'Идентификатор места (может быть не назначено сразу)';
COMMENT ON COLUMN airport.ticket.fare_conditions IS 'Класс обслуживания (должно совпадать с seat.seat_class)';
COMMENT ON COLUMN airport.ticket.amount IS 'Фактическая цена продажи (может отличаться от base_price)';
COMMENT ON COLUMN airport.ticket.status IS 'Статус билета';
COMMENT ON COLUMN airport.ticket.checkin_status IS 'Статус регистрации';
COMMENT ON COLUMN airport.ticket.boarding_time IS 'Время посадки';

-- Примечание: UNIQUE constraint на (flight_id, seat_id) является DEFERRABLE,
-- чтобы позволить временно иметь NULL значения при создании билета без места


