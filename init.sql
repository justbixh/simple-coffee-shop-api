CREATE TABLE menu (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    name       VARCHAR(100)                    NOT NULL,
    category   ENUM('coffee', 'tea', 'pastry') NOT NULL,
    price      DECIMAL(6, 2)                   NOT NULL,  -- exact money, never FLOAT
    available  BOOLEAN                         NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP                       NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO menu (name, category, price, available) VALUES
    ('Espresso',        'coffee', 3.00, TRUE),
    ('Flat White',      'coffee', 4.50, TRUE),
    ('Cappuccino',      'coffee', 4.25, TRUE),
    ('Cold Brew',       'coffee', 4.75, FALSE),
    ('Masala Chai',     'tea',    3.50, TRUE),
    ('Green Tea',       'tea',    3.00, TRUE),
    ('Croissant',       'pastry', 3.25, TRUE),
    ('Banana Bread',    'pastry', 3.75, TRUE);
