-- Создание схем для системы бронирования авиабилетов
-- Схема airport: основная бизнес-логика
-- Схема log: аудит и журналирование
-- Схема reports: денормализованные представления

-- Создание схем
CREATE SCHEMA IF NOT EXISTS airport;
CREATE SCHEMA IF NOT EXISTS log;
CREATE SCHEMA IF NOT EXISTS reports;

-- Комментарии к схемам
COMMENT ON SCHEMA airport IS 'Основная схема для бизнес-логики системы бронирования авиабилетов';
COMMENT ON SCHEMA log IS 'Схема для аудита и журналирования изменений';
COMMENT ON SCHEMA reports IS 'Схема для денормализованных представлений и отчетов';


