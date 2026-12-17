-- a and b were unused generic operation fields.
ALTER TABLE operation_parameter
    DROP COLUMN a,
    DROP COLUMN b;
