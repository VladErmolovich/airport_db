-- Таблицы ядра системы (Core Tables)
-- airport.aircraft - Воздушные суда
-- airport.airport - Аэропорты
-- airport.flight - Рейсы (расписание)
-- airport.seat - Конфигурация мест в самолете

-- ============================================
-- Таблица: airport.aircraft
-- ============================================
CREATE TABLE airport.aircraft (
    aircraft_id SERIAL PRIMARY KEY,
    model VARCHAR(100) NOT NULL,
    manufacturer VARCHAR(100) NOT NULL,
    seats_capacity INT NOT NULL CHECK (seats_capacity > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE airport.aircraft IS 'Воздушные суда';
COMMENT ON COLUMN airport.aircraft.aircraft_id IS 'Уникальный идентификатор воздушного судна';
COMMENT ON COLUMN airport.aircraft.model IS 'Модель самолета (например, Boeing 737-800)';
COMMENT ON COLUMN airport.aircraft.manufacturer IS 'Производитель';
COMMENT ON COLUMN airport.aircraft.seats_capacity IS 'Общее число мест в самолете';

-- ============================================
-- Таблица: airport.airport
-- ============================================
CREATE TABLE airport.airport (
    airport_code CHAR(3) PRIMARY KEY,
    airport_name VARCHAR(200) NOT NULL,
    city VARCHAR(100) NOT NULL,
    country VARCHAR(100) NOT NULL,
    timezone VARCHAR(50) NOT NULL
);

COMMENT ON TABLE airport.airport IS 'Аэропорты';
COMMENT ON COLUMN airport.airport.airport_code IS 'IATA код аэропорта (например, SVO)';
COMMENT ON COLUMN airport.airport.airport_name IS 'Название аэропорта';
COMMENT ON COLUMN airport.airport.city IS 'Город';
COMMENT ON COLUMN airport.airport.country IS 'Страна';
COMMENT ON COLUMN airport.airport.timezone IS 'Часовой пояс';

-- ============================================
-- Таблица: airport.flight
-- ============================================
CREATE TABLE airport.flight (
    flight_id SERIAL PRIMARY KEY,
    flight_number VARCHAR(20) NOT NULL,
    departure_airport_code CHAR(3) NOT NULL REFERENCES airport.airport(airport_code) ON DELETE RESTRICT,
    arrival_airport_code CHAR(3) NOT NULL REFERENCES airport.airport(airport_code) ON DELETE RESTRICT,
    scheduled_departure TIMESTAMPTZ NOT NULL,
    scheduled_arrival TIMESTAMPTZ NOT NULL,
    aircraft_id INT NOT NULL REFERENCES airport.aircraft(aircraft_id) ON DELETE RESTRICT,
    base_price DECIMAL(10,2) NOT NULL CHECK (base_price >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'Scheduled' CHECK (status IN ('Scheduled', 'Delayed', 'Cancelled', 'Completed')),
    CONSTRAINT chk_different_airports CHECK (departure_airport_code != arrival_airport_code),
    CONSTRAINT chk_arrival_after_departure CHECK (scheduled_arrival > scheduled_departure)
);

COMMENT ON TABLE airport.flight IS 'Рейсы (расписание)';
COMMENT ON COLUMN airport.flight.flight_id IS 'Уникальный идентификатор рейса';
COMMENT ON COLUMN airport.flight.flight_number IS 'Номер рейса (например, SU 123)';
COMMENT ON COLUMN airport.flight.departure_airport_code IS 'Код аэропорта вылета';
COMMENT ON COLUMN airport.flight.arrival_airport_code IS 'Код аэропорта прилета';
COMMENT ON COLUMN airport.flight.scheduled_departure IS 'Запланированное время вылета';
COMMENT ON COLUMN airport.flight.scheduled_arrival IS 'Запланированное время прилета';
COMMENT ON COLUMN airport.flight.aircraft_id IS 'Идентификатор воздушного судна';
COMMENT ON COLUMN airport.flight.base_price IS 'Базовая цена билета';
COMMENT ON COLUMN airport.flight.status IS 'Статус рейса';

-- ============================================
-- Таблица: airport.seat
-- ============================================
CREATE TABLE airport.seat (
    seat_id SERIAL PRIMARY KEY,
    aircraft_id INT NOT NULL REFERENCES airport.aircraft(aircraft_id) ON DELETE CASCADE,
    seat_number VARCHAR(10) NOT NULL,
    seat_class VARCHAR(20) NOT NULL CHECK (seat_class IN ('Economy', 'Business', 'First')),
    is_window BOOLEAN NOT NULL DEFAULT FALSE,
    is_aisle BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT uk_seat_aircraft_number UNIQUE (aircraft_id, seat_number)
);

COMMENT ON TABLE airport.seat IS 'Конфигурация мест в самолете';
COMMENT ON COLUMN airport.seat.seat_id IS 'Уникальный идентификатор места';
COMMENT ON COLUMN airport.seat.aircraft_id IS 'Идентификатор воздушного судна';
COMMENT ON COLUMN airport.seat.seat_number IS 'Номер места (например, 12A)';
COMMENT ON COLUMN airport.seat.seat_class IS 'Класс обслуживания';
COMMENT ON COLUMN airport.seat.is_window IS 'Окно';
COMMENT ON COLUMN airport.seat.is_aisle IS 'Проход';


