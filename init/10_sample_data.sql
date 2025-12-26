-- Примеры данных для тестирования системы
-- ВНИМАНИЕ: Этот файл не выполняется автоматически при инициализации
-- Запустите его вручную после создания БД для тестирования

-- ============================================
-- Тестовые данные: Аэропорты
-- ============================================
INSERT INTO airport.airport (airport_code, airport_name, city, country, timezone) VALUES
('SVO', 'Шереметьево', 'Москва', 'Россия', 'Europe/Moscow'),
('DME', 'Домодедово', 'Москва', 'Россия', 'Europe/Moscow'),
('LED', 'Пулково', 'Санкт-Петербург', 'Россия', 'Europe/Moscow'),
('JFK', 'John F. Kennedy International Airport', 'Нью-Йорк', 'США', 'America/New_York'),
('LHR', 'Heathrow Airport', 'Лондон', 'Великобритания', 'Europe/London'),
('CDG', 'Charles de Gaulle Airport', 'Париж', 'Франция', 'Europe/Paris')
ON CONFLICT (airport_code) DO NOTHING;

-- ============================================
-- Тестовые данные: Воздушные суда
-- ============================================
INSERT INTO airport.aircraft (model, manufacturer, seats_capacity) VALUES
('737-800', 'Boeing', 189),
('A320', 'Airbus', 180),
('777-300ER', 'Boeing', 365),
('A350-900', 'Airbus', 325)
ON CONFLICT DO NOTHING;

-- ============================================
-- Тестовые данные: Места в самолете (Boeing 737-800)
-- ============================================
-- Пример: создаем места для Boeing 737-800 (aircraft_id = 1)
-- Эконом класс: ряды 1-30 (места A, B, C, D, E, F)
-- Бизнес класс: ряды 1-5 (места A, C, D, F)

DO $$
DECLARE
    v_aircraft_id INT := 1; -- Boeing 737-800
    v_row INT;
    v_seat_letter CHAR;
    v_seat_class VARCHAR;
    v_is_window BOOLEAN;
    v_is_aisle BOOLEAN;
BEGIN
    -- Бизнес класс (ряды 1-5)
    FOR v_row IN 1..5 LOOP
        FOR v_seat_letter IN ARRAY['A', 'C', 'D', 'F']::CHAR[] LOOP
            v_seat_class := 'Business';
            v_is_window := v_seat_letter IN ('A', 'F');
            v_is_aisle := v_seat_letter IN ('C', 'D');
            
            INSERT INTO airport.seat (aircraft_id, seat_number, seat_class, is_window, is_aisle)
            VALUES (v_aircraft_id, v_row || v_seat_letter, v_seat_class, v_is_window, v_is_aisle)
            ON CONFLICT (aircraft_id, seat_number) DO NOTHING;
        END LOOP;
    END LOOP;
    
    -- Эконом класс (ряды 6-30)
    FOR v_row IN 6..30 LOOP
        FOR v_seat_letter IN ARRAY['A', 'B', 'C', 'D', 'E', 'F']::CHAR[] LOOP
            v_seat_class := 'Economy';
            v_is_window := v_seat_letter IN ('A', 'F');
            v_is_aisle := v_seat_letter IN ('C', 'D');
            
            INSERT INTO airport.seat (aircraft_id, seat_number, seat_class, is_window, is_aisle)
            VALUES (v_aircraft_id, v_row || v_seat_letter, v_seat_class, v_is_window, v_is_aisle)
            ON CONFLICT (aircraft_id, seat_number) DO NOTHING;
        END LOOP;
    END LOOP;
END $$;

-- ============================================
-- Тестовые данные: Рейсы
-- ============================================
INSERT INTO airport.flight (
    flight_number,
    departure_airport_code,
    arrival_airport_code,
    scheduled_departure,
    scheduled_arrival,
    aircraft_id,
    base_price,
    status
) VALUES
('SU 100', 'SVO', 'LED', NOW() + INTERVAL '2 days', NOW() + INTERVAL '2 days' + INTERVAL '1 hour 30 minutes', 1, 5000.00, 'Scheduled'),
('SU 200', 'SVO', 'JFK', NOW() + INTERVAL '3 days', NOW() + INTERVAL '3 days' + INTERVAL '10 hours', 3, 45000.00, 'Scheduled'),
('SU 300', 'LED', 'LHR', NOW() + INTERVAL '5 days', NOW() + INTERVAL '5 days' + INTERVAL '3 hours', 2, 25000.00, 'Scheduled'),
('SU 400', 'DME', 'CDG', NOW() + INTERVAL '1 day', NOW() + INTERVAL '1 day' + INTERVAL '4 hours', 1, 20000.00, 'Scheduled')
ON CONFLICT DO NOTHING;

-- ============================================
-- Тестовые данные: Курсы валют
-- ============================================
INSERT INTO airport.exchange_rate (base_currency, target_currency, rate, valid_from) VALUES
('USD', 'RUB', 75.50, CURRENT_DATE),
('EUR', 'RUB', 82.30, CURRENT_DATE),
('GBP', 'RUB', 95.20, CURRENT_DATE)
ON CONFLICT (base_currency, target_currency, valid_from) DO NOTHING;

-- ============================================
-- Пример создания бронирования через процедуру
-- ============================================
-- Раскомментируйте для тестирования:
/*
BEGIN;

CALL airport.create_booking(
    '{
        "first_name": "Иван",
        "last_name": "Иванов",
        "email": "ivan.test@example.com",
        "phone": "+79001234567",
        "passport_number": "1234567890",
        "passport_country": "Россия",
        "date_of_birth": "1990-01-15"
    }'::JSON,
    ARRAY[
        '{
            "flight_id": 1,
            "seat_id": 10,
            "fare_conditions": "Economy",
            "amount": 5000.00
        }'::JSON
    ]
);

COMMIT;
*/

-- ============================================
-- Проверка данных
-- ============================================
-- SELECT COUNT(*) FROM airport.airport;
-- SELECT COUNT(*) FROM airport.aircraft;
-- SELECT COUNT(*) FROM airport.seat WHERE aircraft_id = 1;
-- SELECT COUNT(*) FROM airport.flight;
-- SELECT * FROM reports.available_flights;


