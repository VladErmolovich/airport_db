-- Триггеры для валидации, расчетов, аудита и предотвращения двойного бронирования

-- ============================================
-- Функция: Валидация соответствия класса места и класса билета
-- ============================================
CREATE OR REPLACE FUNCTION airport.trg_validate_seat_class()
RETURNS TRIGGER AS $$
BEGIN
    -- Если место назначено, проверяем соответствие класса
    IF NEW.seat_id IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1 
            FROM airport.seat s 
            WHERE s.seat_id = NEW.seat_id 
            AND s.seat_class = NEW.fare_conditions
        ) THEN
            RAISE EXCEPTION 'Seat class (%) does not match fare conditions (%)', 
                (SELECT seat_class FROM airport.seat WHERE seat_id = NEW.seat_id),
                NEW.fare_conditions;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION airport.trg_validate_seat_class() IS 'Проверяет соответствие класса места и класса билета';

-- Триггер для валидации класса места
CREATE TRIGGER trg_validate_seat_class
    BEFORE INSERT OR UPDATE ON airport.ticket
    FOR EACH ROW
    EXECUTE FUNCTION airport.trg_validate_seat_class();

-- ============================================
-- Функция: Пересчет общей суммы брони
-- ============================================
CREATE OR REPLACE FUNCTION airport.trg_calculate_booking_total()
RETURNS TRIGGER AS $$
DECLARE
    v_total DECIMAL(10,2);
BEGIN
    -- Пересчитываем сумму для затронутой брони
    IF TG_OP = 'DELETE' THEN
        -- При удалении используем старую запись
        SELECT COALESCE(SUM(amount), 0) INTO v_total
        FROM airport.ticket
        WHERE booking_id = OLD.booking_id;
        
        UPDATE airport.booking
        SET total_amount = v_total
        WHERE booking_id = OLD.booking_id;
        
        RETURN OLD;
    ELSE
        -- При INSERT или UPDATE используем новую запись
        SELECT COALESCE(SUM(amount), 0) INTO v_total
        FROM airport.ticket
        WHERE booking_id = NEW.booking_id;
        
        UPDATE airport.booking
        SET total_amount = v_total
        WHERE booking_id = NEW.booking_id;
        
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION airport.trg_calculate_booking_total() IS 'Пересчитывает общую сумму брони при изменении билетов';

-- Триггер для пересчета суммы брони
CREATE TRIGGER trg_calculate_booking_total
    AFTER INSERT OR UPDATE OR DELETE ON airport.ticket
    FOR EACH ROW
    EXECUTE FUNCTION airport.trg_calculate_booking_total();

-- ============================================
-- Функция: Аудит изменений статуса брони
-- ============================================
CREATE OR REPLACE FUNCTION airport.trg_booking_status_audit()
RETURNS TRIGGER AS $$
BEGIN
    -- Записываем только если статус изменился
    IF OLD.booking_status IS DISTINCT FROM NEW.booking_status THEN
        INSERT INTO log.booking_audit (
            booking_id,
            old_status,
            new_status,
            changed_by,
            changed_at
        ) VALUES (
            NEW.booking_id,
            OLD.booking_status,
            NEW.booking_status,
            COALESCE(current_setting('app.user_id', TRUE), 'system'),
            NOW()
        );
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION airport.trg_booking_status_audit() IS 'Записывает изменения статуса брони в таблицу аудита';

-- Триггер для аудита статуса брони
CREATE TRIGGER trg_booking_status_audit
    AFTER UPDATE ON airport.booking
    FOR EACH ROW
    EXECUTE FUNCTION airport.trg_booking_status_audit();

-- ============================================
-- Функция: Предотвращение двойного бронирования места
-- ============================================
CREATE OR REPLACE FUNCTION airport.trg_prevent_double_booking()
RETURNS TRIGGER AS $$
BEGIN
    -- Проверяем только если место назначено и билет активен
    IF NEW.seat_id IS NOT NULL AND NEW.status != 'Refunded' THEN
        -- Проверяем, не занято ли место другим активным билетом на том же рейсе
        IF EXISTS (
            SELECT 1 
            FROM airport.ticket t
            WHERE t.flight_id = NEW.flight_id
            AND t.seat_id = NEW.seat_id
            AND (TG_OP = 'INSERT' OR t.ticket_id != NEW.ticket_id)
            AND t.status != 'Refunded'
        ) THEN
            RAISE EXCEPTION 'Seat % is already booked for flight %', 
                (SELECT seat_number FROM airport.seat WHERE seat_id = NEW.seat_id),
                NEW.flight_id;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION airport.trg_prevent_double_booking() IS 'Предотвращает двойное бронирование места на рейсе';

-- Триггер для предотвращения двойного бронирования
CREATE TRIGGER trg_prevent_double_booking
    BEFORE INSERT OR UPDATE ON airport.ticket
    FOR EACH ROW
    EXECUTE FUNCTION airport.trg_prevent_double_booking();

