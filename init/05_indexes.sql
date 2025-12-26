-- Стратегические индексы для оптимизации производительности
-- Включает составные индексы, частичные индексы и покрывающие индексы

-- ============================================
-- Индексы для таблицы airport.flight
-- ============================================

-- Поиск вылетов по аэропорту и времени
CREATE INDEX idx_flight_departure ON airport.flight(departure_airport_code, scheduled_departure);

-- Поиск прилетов по аэропорту и времени
CREATE INDEX idx_flight_arrival ON airport.flight(arrival_airport_code, scheduled_arrival);

-- Поиск рейсов по статусу и времени вылета
CREATE INDEX idx_flight_status_departure ON airport.flight(status, scheduled_departure) WHERE status IN ('Scheduled', 'Delayed');

-- ============================================
-- Индексы для таблицы airport.ticket
-- ============================================

-- Быстрая проверка на регистрацию по рейсу и пассажиру
CREATE INDEX idx_ticket_flight_passenger ON airport.ticket(flight_id, passenger_id);

-- Покрывающий индекс для шлюза посадки (включает часто используемые поля)
CREATE INDEX idx_ticket_number_status ON airport.ticket(ticket_number, status) 
    INCLUDE (passenger_id, flight_id, seat_id, checkin_status);

-- Поиск билетов по брони
CREATE INDEX idx_ticket_booking ON airport.ticket(booking_id);

-- Поиск билетов по статусу для отчетов
CREATE INDEX idx_ticket_status ON airport.ticket(status) WHERE status IN ('Issued', 'Boarded', 'No-show');

-- ============================================
-- Индексы для таблицы airport.passenger
-- ============================================

-- Поиск пассажиров по имени и фамилии
CREATE INDEX idx_passenger_name ON airport.passenger(last_name, first_name);

-- Поиск по email (уже есть UNIQUE индекс, но явно указываем)
-- CREATE UNIQUE INDEX уже создан через UNIQUE constraint

-- Поиск по номеру паспорта (уже есть UNIQUE индекс)
-- CREATE UNIQUE INDEX уже создан через UNIQUE constraint

-- ============================================
-- Индексы для таблицы airport.booking
-- ============================================

-- Частичный индекс для очистки устаревших броней (только Pending)
CREATE INDEX idx_booking_created_status ON airport.booking(created_at, booking_status) 
    WHERE booking_status = 'Pending';

-- Поиск броней по статусу
CREATE INDEX idx_booking_status ON airport.booking(booking_status);

-- Поиск броней по пассажиру
CREATE INDEX idx_booking_passenger ON airport.booking(passenger_id);

-- Поиск по booking_ref (уже есть UNIQUE индекс через constraint)

-- ============================================
-- Индексы для таблицы airport.seat
-- ============================================

-- Для подбора свободных мест по самолету и классу
CREATE INDEX idx_seat_aircraft_class ON airport.seat(aircraft_id, seat_class);

-- Поиск мест по самолету (для валидации)
CREATE INDEX idx_seat_aircraft ON airport.seat(aircraft_id);

-- ============================================
-- Индексы для таблицы airport.payment
-- ============================================

-- Поиск платежей по статусу
CREATE INDEX idx_payment_status ON airport.payment(payment_status);

-- Поиск платежей по дате создания
CREATE INDEX idx_payment_created ON airport.payment(created_at);

-- ============================================
-- Индексы для таблицы airport.baggage
-- ============================================

-- Поиск багажа по билету
CREATE INDEX idx_baggage_ticket ON airport.baggage(ticket_id);

-- Поиск багажа по статусу
CREATE INDEX idx_baggage_status ON airport.baggage(status);

-- ============================================
-- Индексы для таблицы log.booking_audit
-- ============================================

-- Поиск записей аудита по брони
CREATE INDEX idx_booking_audit_booking ON log.booking_audit(booking_id);

-- Поиск записей аудита по времени изменения
CREATE INDEX idx_booking_audit_changed_at ON log.booking_audit(changed_at DESC);

-- ============================================
-- Индексы для таблицы airport.exchange_rate
-- ============================================

-- Поиск актуальных курсов валют
CREATE INDEX idx_exchange_rate_currencies ON airport.exchange_rate(base_currency, target_currency, valid_from DESC);

-- Поиск курсов по дате действия
CREATE INDEX idx_exchange_rate_valid_from ON airport.exchange_rate(valid_from DESC);


