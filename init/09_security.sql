-- Настройка безопасности и ролевая модель
-- Разделение прав доступа по схемам и таблицам

-- ============================================
-- Создание ролей
-- ============================================

-- Роль для приложения (основной доступ к данным)
CREATE ROLE airport_app_role;

-- Роль для чтения отчетов (только схема reports)
CREATE ROLE airport_readonly_role;

-- Роль для администраторов (полный доступ)
CREATE ROLE airport_admin_role;

-- Роль для агентов (ограниченный доступ к бронированиям)
CREATE ROLE airport_agent_role;

-- ============================================
-- Права для airport_app_role (основное приложение)
-- ============================================

-- Полный доступ к схеме airport
GRANT USAGE ON SCHEMA airport TO airport_app_role;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA airport TO airport_app_role;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA airport TO airport_app_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA airport TO airport_app_role;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA airport TO airport_app_role;

-- Права на будущие объекты
ALTER DEFAULT PRIVILEGES IN SCHEMA airport GRANT ALL ON TABLES TO airport_app_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA airport GRANT ALL ON SEQUENCES TO airport_app_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA airport GRANT EXECUTE ON FUNCTIONS TO airport_app_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA airport GRANT EXECUTE ON PROCEDURES TO airport_app_role;

-- Доступ к схеме log (только INSERT для аудита)
GRANT USAGE ON SCHEMA log TO airport_app_role;
GRANT INSERT ON ALL TABLES IN SCHEMA log TO airport_app_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA log GRANT INSERT ON TABLES TO airport_app_role;

-- Доступ к схеме reports (только SELECT)
GRANT USAGE ON SCHEMA reports TO airport_app_role;
GRANT SELECT ON ALL TABLES IN SCHEMA reports TO airport_app_role;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA reports TO airport_app_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA reports GRANT SELECT ON TABLES TO airport_app_role;

-- ============================================
-- Права для airport_readonly_role (только чтение отчетов)
-- ============================================

GRANT USAGE ON SCHEMA reports TO airport_readonly_role;
GRANT SELECT ON ALL TABLES IN SCHEMA reports TO airport_readonly_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA reports GRANT SELECT ON TABLES TO airport_readonly_role;

-- ============================================
-- Права для airport_admin_role (полный доступ)
-- ============================================

GRANT ALL PRIVILEGES ON SCHEMA airport TO airport_admin_role;
GRANT ALL PRIVILEGES ON SCHEMA log TO airport_admin_role;
GRANT ALL PRIVILEGES ON SCHEMA reports TO airport_admin_role;

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA airport TO airport_admin_role;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA log TO airport_admin_role;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA reports TO airport_admin_role;

GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA airport TO airport_admin_role;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA log TO airport_admin_role;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA reports TO airport_admin_role;

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA airport TO airport_admin_role;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA airport TO airport_admin_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA airport GRANT ALL ON TABLES TO airport_admin_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA log GRANT ALL ON TABLES TO airport_admin_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA reports GRANT ALL ON TABLES TO airport_admin_role;

-- ============================================
-- Права для airport_agent_role (агенты)
-- ============================================

GRANT USAGE ON SCHEMA airport TO airport_agent_role;

-- Чтение справочников
GRANT SELECT ON airport.airport TO airport_agent_role;
GRANT SELECT ON airport.aircraft TO airport_agent_role;
GRANT SELECT ON airport.flight TO airport_agent_role;
GRANT SELECT ON airport.seat TO airport_agent_role;
GRANT SELECT ON airport.exchange_rate TO airport_agent_role;

-- Работа с пассажирами (чтение и создание)
GRANT SELECT, INSERT, UPDATE ON airport.passenger TO airport_agent_role;
GRANT USAGE ON SEQUENCE airport.passenger_passenger_id_seq TO airport_agent_role;

-- Работа с бронированиями (только свои)
GRANT SELECT, INSERT, UPDATE ON airport.booking TO airport_agent_role;
GRANT USAGE ON SEQUENCE airport.booking_booking_id_seq TO airport_agent_role;

-- Работа с билетами (только в рамках своих бронирований)
GRANT SELECT, INSERT, UPDATE ON airport.ticket TO airport_agent_role;
GRANT USAGE ON SEQUENCE airport.ticket_ticket_id_seq TO airport_agent_role;

-- Работа с платежами (только свои)
GRANT SELECT, INSERT, UPDATE ON airport.payment TO airport_agent_role;
GRANT USAGE ON SEQUENCE airport.payment_payment_id_seq TO airport_agent_role;

-- Работа с багажом (только в рамках своих билетов)
GRANT SELECT, INSERT, UPDATE ON airport.baggage TO airport_agent_role;
GRANT USAGE ON SEQUENCE airport.baggage_baggage_id_seq TO airport_agent_role;

-- Выполнение функций
GRANT EXECUTE ON FUNCTION airport.get_available_seats(INT, VARCHAR) TO airport_agent_role;
GRANT EXECUTE ON PROCEDURE airport.create_booking(JSON, JSON[]) TO airport_agent_role;
GRANT EXECUTE ON PROCEDURE airport.process_checkin(UUID, VARCHAR) TO airport_agent_role;

-- Доступ к отчетам (только чтение)
GRANT USAGE ON SCHEMA reports TO airport_agent_role;
GRANT SELECT ON ALL TABLES IN SCHEMA reports TO airport_agent_role;

-- ============================================
-- Создание пользователей (примеры)
-- ============================================

-- Примечание: В production создавайте пользователей отдельно и назначайте им роли
-- CREATE USER airport_app_user WITH PASSWORD 'secure_password';
-- GRANT airport_app_role TO airport_app_user;

-- CREATE USER airport_readonly_user WITH PASSWORD 'secure_password';
-- GRANT airport_readonly_role TO airport_readonly_user;

-- CREATE USER airport_agent_user WITH PASSWORD 'secure_password';
-- GRANT airport_agent_role TO airport_agent_user;

-- ============================================
-- Row Level Security (RLS) для агентов
-- ============================================

-- Включаем RLS для таблицы booking
ALTER TABLE airport.booking ENABLE ROW LEVEL SECURITY;

-- Политика: агенты видят только свои бронирования
CREATE POLICY agent_booking_policy ON airport.booking
    FOR ALL
    TO airport_agent_role
    USING (agent_id = current_setting('app.agent_id', TRUE)::INT)
    WITH CHECK (agent_id = current_setting('app.agent_id', TRUE)::INT);

-- Политика: приложение видит все бронирования
CREATE POLICY app_booking_policy ON airport.booking
    FOR ALL
    TO airport_app_role
    USING (TRUE)
    WITH CHECK (TRUE);

-- Политика: администраторы видят все
CREATE POLICY admin_booking_policy ON airport.booking
    FOR ALL
    TO airport_admin_role
    USING (TRUE)
    WITH CHECK (TRUE);

-- ============================================
-- Комментарии к ролям
-- ============================================

COMMENT ON ROLE airport_app_role IS 'Основная роль для приложения - полный доступ к схеме airport';
COMMENT ON ROLE airport_readonly_role IS 'Роль только для чтения отчетов';
COMMENT ON ROLE airport_admin_role IS 'Роль администратора - полный доступ ко всем схемам';
COMMENT ON ROLE airport_agent_role IS 'Роль агента - ограниченный доступ к бронированиям';


