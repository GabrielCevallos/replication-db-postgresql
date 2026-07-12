CREATE ROLE replicator WITH REPLICATION LOGIN PASSWORD 'replica_pass';

CREATE TABLE ventas (
    id SERIAL PRIMARY KEY,
    producto VARCHAR(100) NOT NULL,
    cantidad INTEGER NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    fecha TIMESTAMP DEFAULT NOW()
);

INSERT INTO ventas (producto, cantidad, precio) VALUES
    ('Laptop', 5, 999.99),
    ('Mouse', 20, 15.50),
    ('Teclado', 10, 45.00),
    ('Monitor', 8, 350.00),
    ('USB 64GB', 50, 12.99);
