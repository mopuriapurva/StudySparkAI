-- Seed data for development & manual exploration (safe demo user)
-- Demo account: demo@studyspark.app / StudySpark@123
-- Password hash generated with PBKDF2-SHA256 compatible with backend SecurityService

INSERT INTO schema_migrations (version)
VALUES ('001_initial_schema')
ON CONFLICT (version) DO NOTHING;
