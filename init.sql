
\echo 'Инициализация базы данных системы бронирования авиабилетов...'

\i init/00_init.sql
\i init/01_schemas.sql
\i init/02_core_tables.sql
\i init/03_booking_tables.sql
\i init/04_finance_audit_tables.sql
\i init/05_indexes.sql
\i init/06_triggers.sql
\i init/07_functions.sql
\i init/08_views.sql
\i init/09_security.sql

\echo 'Инициализация завершена успешно!'


