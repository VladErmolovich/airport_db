-- Представления (Views) для отчетов и аналитики
-- Схема reports содержит денормализованные представления для производительности

-- ============================================
-- Представление: Ежедневные вылеты
-- ============================================
CREATE OR REPLACE VIEW reports.daily_departures AS
SELECT 
    f.flight_id,
    f.flight_number,
    f.departure_airport_code,
    dep.airport_name AS departure_airport_name,
    dep.city AS departure_city,
    f.arrival_airport_code,
    arr.airport_name AS arrival_airport_name,
    arr.city AS arrival_city,
    f.scheduled_departure,
    f.scheduled_arrival,
    f.status,
    COUNT(DISTINCT t.ticket_id) AS passengers_count,
    COUNT(DISTINCT CASE WHEN t.checkin_status = TRUE THEN t.ticket_id END) AS checked_in_count,
    COUNT(DISTINCT CASE WHEN t.status = 'Boarded' THEN t.ticket_id END) AS boarded_count,
    a.seats_capacity,
    a.seats_capacity - COUNT(DISTINCT t.ticket_id) AS available_seats
FROM airport.flight f
INNER JOIN airport.airport dep ON dep.airport_code = f.departure_airport_code
INNER JOIN airport.airport arr ON arr.airport_code = f.arrival_airport_code
INNER JOIN airport.aircraft a ON a.aircraft_id = f.aircraft_id
LEFT JOIN airport.ticket t ON t.flight_id = f.flight_id AND t.status != 'Refunded'
GROUP BY 
    f.flight_id,
    f.flight_number,
    f.departure_airport_code,
    dep.airport_name,
    dep.city,
    f.arrival_airport_code,
    arr.airport_name,
    arr.city,
    f.scheduled_departure,
    f.scheduled_arrival,
    f.status,
    a.seats_capacity
ORDER BY f.scheduled_departure;

COMMENT ON VIEW reports.daily_departures IS 
    'Сводка по вылетам на день с количеством пассажиров и статусом';

-- ============================================
-- Представление: Загрузка самолетов по месяцам
-- ============================================
CREATE OR REPLACE VIEW reports.aircraft_utilization AS
SELECT 
    a.aircraft_id,
    a.model,
    a.manufacturer,
    a.seats_capacity,
    DATE_TRUNC('month', f.scheduled_departure) AS month,
    COUNT(DISTINCT f.flight_id) AS flights_count,
    COUNT(DISTINCT t.ticket_id) AS total_passengers,
    ROUND(
        COUNT(DISTINCT t.ticket_id)::NUMERIC / 
        NULLIF(COUNT(DISTINCT f.flight_id) * a.seats_capacity, 0) * 100, 
        2
    ) AS utilization_percent,
    SUM(t.amount) AS total_revenue
FROM airport.aircraft a
INNER JOIN airport.flight f ON f.aircraft_id = a.aircraft_id
LEFT JOIN airport.ticket t ON t.flight_id = f.flight_id AND t.status != 'Refunded'
WHERE f.scheduled_departure >= DATE_TRUNC('month', CURRENT_DATE - INTERVAL '12 months')
GROUP BY 
    a.aircraft_id,
    a.model,
    a.manufacturer,
    a.seats_capacity,
    DATE_TRUNC('month', f.scheduled_departure)
ORDER BY month DESC, a.aircraft_id;

COMMENT ON VIEW reports.aircraft_utilization IS 
    'Загрузка самолетов по месяцам с метриками использования';

-- ============================================
-- Представление: Отчет по продажам агентов
-- ============================================
CREATE OR REPLACE VIEW reports.agent_sales AS
SELECT 
    b.agent_id,
    COUNT(DISTINCT b.booking_id) AS bookings_count,
    COUNT(DISTINCT t.ticket_id) AS tickets_count,
    SUM(b.total_amount) AS total_sales,
    SUM(p.payment_amount) AS total_payments,
    COUNT(DISTINCT CASE WHEN b.booking_status = 'Confirmed' THEN b.booking_id END) AS confirmed_bookings,
    COUNT(DISTINCT CASE WHEN b.booking_status = 'Cancelled' THEN b.booking_id END) AS cancelled_bookings,
    MIN(b.created_at) AS first_booking_date,
    MAX(b.created_at) AS last_booking_date
FROM airport.booking b
LEFT JOIN airport.ticket t ON t.booking_id = b.booking_id
LEFT JOIN airport.payment p ON p.booking_id = b.booking_id
WHERE b.agent_id IS NOT NULL
GROUP BY b.agent_id
ORDER BY total_sales DESC;

COMMENT ON VIEW reports.agent_sales IS 
    'Отчет по продажам агентов с метриками продаж и конверсии';

-- ============================================
-- Материализованное представление: Доступные рейсы
-- ============================================
CREATE MATERIALIZED VIEW reports.available_flights AS
SELECT 
    f.flight_id,
    f.flight_number,
    f.departure_airport_code,
    dep.airport_name AS departure_airport_name,
    dep.city AS departure_city,
    dep.country AS departure_country,
    f.arrival_airport_code,
    arr.airport_name AS arrival_airport_name,
    arr.city AS arrival_city,
    arr.country AS arrival_country,
    f.scheduled_departure,
    f.scheduled_arrival,
    f.status,
    f.base_price,
    a.model AS aircraft_model,
    a.seats_capacity,
    COUNT(DISTINCT t.ticket_id) AS booked_seats,
    a.seats_capacity - COUNT(DISTINCT t.ticket_id) AS available_seats,
    MIN(CASE 
        WHEN t.fare_conditions = 'Economy' THEN t.amount 
        ELSE NULL 
    END) AS min_economy_price,
    MIN(CASE 
        WHEN t.fare_conditions = 'Business' THEN t.amount 
        ELSE NULL 
    END) AS min_business_price,
    MIN(CASE 
        WHEN t.fare_conditions = 'First' THEN t.amount 
        ELSE NULL 
    END) AS min_first_price
FROM airport.flight f
INNER JOIN airport.airport dep ON dep.airport_code = f.departure_airport_code
INNER JOIN airport.airport arr ON arr.airport_code = f.arrival_airport_code
INNER JOIN airport.aircraft a ON a.aircraft_id = f.aircraft_id
LEFT JOIN airport.ticket t ON t.flight_id = f.flight_id AND t.status != 'Refunded'
WHERE f.status IN ('Scheduled', 'Delayed')
AND f.scheduled_departure >= NOW()
GROUP BY 
    f.flight_id,
    f.flight_number,
    f.departure_airport_code,
    dep.airport_name,
    dep.city,
    dep.country,
    f.arrival_airport_code,
    arr.airport_name,
    arr.city,
    arr.country,
    f.scheduled_departure,
    f.scheduled_arrival,
    f.status,
    f.base_price,
    a.model,
    a.seats_capacity;

-- Создаем уникальный индекс для материализованного представления
CREATE UNIQUE INDEX idx_available_flights_flight_id ON reports.available_flights(flight_id);

-- Индексы для быстрого поиска
CREATE INDEX idx_available_flights_departure ON reports.available_flights(departure_airport_code, scheduled_departure);
CREATE INDEX idx_available_flights_arrival ON reports.available_flights(arrival_airport_code, scheduled_arrival);
CREATE INDEX idx_available_flights_dates ON reports.available_flights(scheduled_departure, scheduled_arrival);

COMMENT ON MATERIALIZED VIEW reports.available_flights IS 
    'Денормализованный список рейсов с количеством свободных мест и минимальными ценами. Требует периодического обновления (REFRESH MATERIALIZED VIEW)';

-- Функция для обновления материализованного представления
CREATE OR REPLACE FUNCTION reports.refresh_available_flights()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY reports.available_flights;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION reports.refresh_available_flights() IS 
    'Обновляет материализованное представление available_flights';

