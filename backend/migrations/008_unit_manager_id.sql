-- Rename the unit manager label to a person identifier.
ALTER TABLE unit
    CHANGE COLUMN manager_name manager_id INT NULL;
