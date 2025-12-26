-- Функции и процедуры для бизнес-логики системы бронирования

-- ============================================
-- Функция: Получение списка свободных мест на рейсе
-- ============================================
CREATE OR REPLACE FUNCTION airport.get_available_seats(
    p_flight_id INT,
    p_fare_conditions VARCHAR DEFAULT NULL
)
RETURNS TABLE (
    seat_id INT,
    seat_number VARCHAR,
    seat_class VARCHAR,
    is_window BOOLEAN,
    is_aisle BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        s.seat_id,
        s.seat_number,
        s.seat_class,
        s.is_window,
        s.is_aisle
    FROM airport.flight f
    INNER JOIN airport.seat s ON s.aircraft_id = f.aircraft_id
    WHERE f.flight_id = p_flight_id
    AND s.seat_class = COALESCE(p_fare_conditions, s.seat_class)
    AND NOT EXISTS (
        SELECT 1 
        FROM airport.ticket t
        WHERE t.flight_id = p_flight_id
        AND t.seat_id = s.seat_id
        AND t.status != 'Refunded'
    )
    ORDER BY s.seat_number;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION airport.get_available_seats(INT, VARCHAR) IS 
    'Возвращает список свободных мест на рейсе для заданного класса обслуживания';

-- ============================================
-- Процедура: Создание бронирования (атомарная операция)
-- ============================================
CREATE OR REPLACE PROCEDURE airport.create_booking(
    p_passenger_data JSON,
    p_flight_seats JSON[]
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_passenger_id INT;
    v_booking_id INT;
    v_flight_seat JSON;
    v_flight_id INT;
    v_seat_id INT;
    v_fare_conditions VARCHAR;
    v_amount DECIMAL(10,2);
    v_base_price DECIMAL(10,2);
BEGIN
    -- Начинаем транзакцию (вызывается извне)
    
    -- Шаг 1: Создаем или находим пассажира
    INSERT INTO airport.passenger (
        first_name,
        last_name,
        email,
        phone,
        passport_number,
        passport_country,
        date_of_birth
    ) VALUES (
        p_passenger_data->>'first_name',
        p_passenger_data->>'last_name',
        p_passenger_data->>'email',
        p_passenger_data->>'phone',
        p_passenger_data->>'passport_number',
        p_passenger_data->>'passport_country',
        (p_passenger_data->>'date_of_birth')::DATE
    )
    ON CONFLICT (email) DO UPDATE SET
        phone = EXCLUDED.phone
    RETURNING passenger_id INTO v_passenger_id;
    
    -- Если не вставили, значит пассажир уже существует
    IF v_passenger_id IS NULL THEN
        SELECT passenger_id INTO v_passenger_id
        FROM airport.passenger
        WHERE email = p_passenger_data->>'email';
    END IF;
    
    -- Шаг 2: Создаем бронь
    INSERT INTO airport.booking (
        passenger_id,
        booking_status
    ) VALUES (
        v_passenger_id,
        'Pending'
    )
    RETURNING booking_id INTO v_booking_id;
    
    -- Шаг 3: Создаем билеты для каждого рейса/места
    FOREACH v_flight_seat IN ARRAY p_flight_seats
    LOOP
        v_flight_id := (v_flight_seat->>'flight_id')::INT;
        v_seat_id := NULLIF((v_flight_seat->>'seat_id')::INT, 0);
        v_fare_conditions := v_flight_seat->>'fare_conditions';
        
        -- Блокируем рейс для предотвращения гонки
        SELECT base_price INTO v_base_price
        FROM airport.flight
        WHERE flight_id = v_flight_id
        FOR UPDATE;
        
        -- Используем базовую цену или переданную цену
        v_amount := COALESCE((v_flight_seat->>'amount')::DECIMAL(10,2), v_base_price);
        
        -- Создаем билет
        INSERT INTO airport.ticket (
            booking_id,
            flight_id,
            passenger_id,
            seat_id,
            fare_conditions,
            amount,
            status
        ) VALUES (
            v_booking_id,
            v_flight_id,
            v_passenger_id,
            v_seat_id,
            v_fare_conditions,
            v_amount,
            'Issued'
        );
    END LOOP;
    
    -- Коммит транзакции должен быть вызван извне
END;
$$;

COMMENT ON PROCEDURE airport.create_booking(JSON, JSON[]) IS 
    'Атомарно создает бронь, пассажира (или находит существующего) и билеты. Использует блокировки для предотвращения гонки';

-- ============================================
-- Процедура: Онлайн-регистрация на рейс
-- ============================================
CREATE OR REPLACE PROCEDURE airport.process_checkin(
    p_ticket_number UUID,
    p_seat_number VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ticket RECORD;
    v_seat_id INT;
    v_flight_id INT;
    v_scheduled_departure TIMESTAMPTZ;
BEGIN
    -- Находим билет
    SELECT t.*, f.flight_id, f.scheduled_departure INTO v_ticket, v_flight_id, v_scheduled_departure
    FROM airport.ticket t
    INNER JOIN airport.flight f ON f.flight_id = t.flight_id
    WHERE t.ticket_number = p_ticket_number
    AND t.status = 'Issued'
    FOR UPDATE OF t;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ticket not found or invalid status';
    END IF;
    
    -- Проверяем, что рейс еще не вылетел
    IF v_scheduled_departure < NOW() THEN
        RAISE EXCEPTION 'Flight has already departed';
    END IF;
    
    -- Если место указано, находим его
    IF p_seat_number IS NOT NULL THEN
        SELECT s.seat_id INTO v_seat_id
        FROM airport.seat s
        WHERE s.aircraft_id = (
            SELECT aircraft_id FROM airport.flight WHERE flight_id = v_flight_id
        )
        AND s.seat_number = p_seat_number
        AND s.seat_class = v_ticket.fare_conditions;
        
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Seat % not found or class mismatch', p_seat_number;
        END IF;
        
        -- Проверяем, что место свободно
        IF EXISTS (
            SELECT 1 
            FROM airport.ticket t2
            WHERE t2.flight_id = v_flight_id
            AND t2.seat_id = v_seat_id
            AND t2.ticket_id != v_ticket.ticket_id
            AND t2.status != 'Refunded'
        ) THEN
            RAISE EXCEPTION 'Seat % is already taken', p_seat_number;
        END IF;
    END IF;
    
    -- Обновляем билет
    UPDATE airport.ticket
    SET 
        seat_id = COALESCE(v_seat_id, seat_id),
        checkin_status = TRUE,
        boarding_time = NOW() + INTERVAL '30 minutes' -- Пример: посадка через 30 минут
    WHERE ticket_id = v_ticket.ticket_id;
    
END;
$$;

COMMENT ON PROCEDURE airport.process_checkin(UUID, VARCHAR) IS 
    'Выполняет онлайн-регистрацию: проверяет билет, назначает (или подтверждает) место, обновляет статусы';

-- ============================================
-- Функция: Генерация манифеста рейса
-- ============================================
CREATE OR REPLACE FUNCTION airport.generate_flight_manifest(
    p_flight_id INT
)
RETURNS TABLE (
    ticket_number UUID,
    passenger_name VARCHAR,
    seat_number VARCHAR,
    fare_conditions VARCHAR,
    checkin_status BOOLEAN,
    boarding_time TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.ticket_number,
        (p.first_name || ' ' || p.last_name)::VARCHAR AS passenger_name,
        s.seat_number,
        t.fare_conditions,
        t.checkin_status,
        t.boarding_time
    FROM airport.ticket t
    INNER JOIN airport.passenger p ON p.passenger_id = t.passenger_id
    LEFT JOIN airport.seat s ON s.seat_id = t.seat_id
    WHERE t.flight_id = p_flight_id
    AND t.status IN ('Issued', 'Boarded')
    ORDER BY 
        CASE 
            WHEN s.seat_number IS NULL THEN 'ZZZ'
            ELSE s.seat_number
        END,
        p.last_name,
        p.first_name;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION airport.generate_flight_manifest(INT) IS 
    'Возвращает список пассажиров с данными для манифеста рейса';

