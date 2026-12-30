BEGIN;

GRANT SELECT, INSERT, UPDATE, DELETE
    ON metalift.push_devices
    TO metalift_app;
GRANT SELECT, INSERT, UPDATE
    ON metalift.push_delivery_outbox
    TO metalift_app;
GRANT USAGE, SELECT
    ON SEQUENCE metalift.push_delivery_outbox_id_seq
    TO metalift_app;

COMMIT;
