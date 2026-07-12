# COMPARATIVA: PostgreSQL (WAL) vs MariaDB (Binlog) — Replicación

| Criterio | PostgreSQL (WAL - Replicación Física) | MariaDB (Binlog - Replicación Lógica) |
|---|---|---|
| **Mecanismo de registro** | Write-Ahead Logs (WAL): registra cambios a nivel de bytes en los archivos de datos, en segmentos de 16MB | Binary Log (Binlog): registra eventos de cambios a nivel lógico (sentencias SQL o filas modificadas) |
| **Nivel de replicación** | **Física (byte a byte)**: copia exacta del directorio de datos. La réplica es un clon bit-a-bit del maestro | **Lógica (evento a evento)**: envía eventos de cambios que la réplica re-ejecuta. Puede haber diferencias de almacenamiento |
| **Archivo de configuración** | `postgresql.conf`: `wal_level=replica`, `max_wal_senders`, `wal_keep_size` | `my.cnf`: `log_bin`, `server-id`, `binlog_format`, `binlog_row_image` |
| **Archivo de conexión/autenticación** | `pg_hba.conf`: control de acceso por IP y usuario para conexiones de replicación | `my.cnf` + `CHANGE MASTER TO`: usuario y permisos configurados en el servidor |
| **Formato del log** | WAL segmentado en archivos binarios (16MB), ej: `000000010000000000000001` | Archivos binarios: `mysql-bin.000001`, con eventos tipados (QUERY, ROWS, etc.) |
| **Inicio de réplica** | `pg_basebackup`: clona directorio de datos + WAL. Se crea archivo `standby.signal` | `CHANGE MASTER TO` + `START SLAVE`: la réplica solicita eventos del binlog desde una posición |
| **Lectura en réplica** | **Hot Standby**: acepta consultas de lectura simultáneamente con replicación (`hot_standby=on`) | **Slave con `read_only`**: acepta lecturas, requiere `read_only=1` explícito |
| **Escritura en réplica** | Las réplicas **rechazan** escrituras (modo standby, solo lecturas) | Con `read_only` rechazan escrituras; con `log_slave_updates` permiten encadenamiento |
| **Replicación en cascada** | Soportada: réplica puede ser maestro de otra réplica (daisy-chain) | Soportada: Master→Slave→Slave con `log_slave_updates` |
| **Failover manual** | Eliminar `standby.signal` y reiniciar el nodo para promoverlo a maestro | `STOP SLAVE; RESET SLAVE ALL;` para desvincular y promover a primario |
| **Split-Brain** | Sin mecanismo integrado; requiere herramientas externas (Patroni, repmgr, pgpool) | Sin prevención en replicación básica; Galera sí lo resuelve con synchronous replication |
| **Consistencia** | **Consistencia fuerte** en síncrona: WAL garantiza escritura antes de confirmar. En asíncrona: eventual | **Consistencia eventual**: eventos replicados con latencia; posible divergencia temporal |
| **Tolerancia a fallos** | Se detiene maestro, se promueve réplica manualmente. Sin auto-failover nativo | Se detiene maestro, se ejecuta `RESET SLAVE` en esclavo para promoverlo. Sin auto-failover nativo |
| **Rendimiento de lectura** | Excelente: hot standby permite lecturas paralelas sin impactar al maestro | Excelente: slave maneja lecturas pesadas sin impactar al maestro |
| **Uso de red** | Transfiere archivos WAL completos (puede ser más pesado en tráfico de red) | Transfiere solo eventos de cambios (más eficiente en ancho de banda) |
| **Configuración en Docker** | Red bridge, contenedores con puertos 5432/5433/5434, volúmenes por nodo | Red bridge, contenedores con puertos 3306/3307/3308, volúmenes por nodo |
| **Ventaja principal** | Copia física garantiza 100% consistencia, ideal para recuperación point-in-time | Más flexible: replica solo ciertas tablas, filtra bases, formatos mixtos de log |
| **Desventaja principal** | No filtra tablas/bases; replica directorio completo. Failover manual complejo | Puede tener divergencias; overhead de parsing del formato lógico |

## Conceptos Clave

| Concepto | Definición | Ejemplo en este Lab |
|---|---|---|
| **WAL (Write-Ahead Logging)** | Los cambios se escriben en el log ANTES de modificarse los archivos de datos | PostgreSQL genera segmentos WAL de 16MB que las réplicas reciben y aplican |
| **Binlog (Binary Logging)** | MariaDB registra eventos de cambios en archivos binarios separados del directorio de datos | Los eventos se envían a la réplica que los re-ejecuta |
| **Replicación Física** | Se copian los bytes exactos del maestro a la réplica (clon idéntico) | `pg_basebackup` clona todo el directorio de datos |
| **Replicación Lógica** | Se envían eventos de cambios que la réplica re-ejecuta | `CHANGE MASTER TO` en MariaDB envía sentencias/filas modificadas |
| **Failover** | Proceso de cambiar el nodo primario cuando el maestro cae | Se detiene `pg_master`, se elimina `standby.signal` de réplica 1, se reinicia |
| **Consistencia Eventual** | Los datos del maestro llegarán a las réplicas con un pequeño retraso | Tras INSERT en maestro, las réplicas muestran los datos en ~1-3 segundos |
| **Split-Brain** | Riesgo de que dos nodos acepten escrituras simultáneamente tras una falla | El maestro caído podría seguir escribiendo localmente si no se aísla |
| **Hot Standby** | Réplica en modo lectura que acepta consultas mientras recibe replicación | Las réplicas permiten SELECT pero rechazan INSERT/UPDATE/DELETE |
