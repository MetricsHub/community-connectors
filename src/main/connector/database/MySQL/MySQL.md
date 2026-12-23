The **MySQL** connector monitors [MySQL](https://www.mysql.com/) servers, on Linux and Windows. MetricsHub logs in to MySQL with JDBC, like any client application, and reads the server status variables (`SHOW GLOBAL STATUS`). They tell whether connections are running out, whether queries are slow or blocked by locks, and whether the InnoDB buffer pool is large enough.

## What is monitored on the MySQL server

- **Connections**: open and active ones, the configured maximum, failed attempts, and clients that disconnected without closing their session
- **Queries**: total and slow queries, and `SELECT` statements stopped because they exceeded their maximum execution time
- **InnoDB buffer pool**: clean, modified and free memory, reads served from memory or from disk, read-ahead
- **InnoDB storage**: reads and writes on disk, pending operations, doublewrite buffer, open files
- **Rows and locks**: rows read, inserted, updated and deleted, row lock waits and their duration, table locks that had to wait
- **Temporary tables** created in memory and on disk, and **table cache** hits, misses and overflows
- **Server**: threads, network traffic, uptime, and events that the Performance Schema could not record

The counters are for the whole server, not for each schema, table or account. Replication lag and errors are not collected periodically: only the `MySQL_replicationStatus` tool shows them, on demand.

## Which MySQL versions are supported?

MySQL 8.0 and later. The version is not checked, so the connector is also activated on MySQL 5.7, but some of its tools need tables that only exist since 8.0. The detection rules out MariaDB, which has its own connector: [MariaDB](../MariaDB/MariaDB.md).

## Create the MySQL monitoring account

```sql
CREATE USER 'metricshub'@'<metricshub-address>' IDENTIFIED BY '<password>';
GRANT PROCESS ON *.* TO 'metricshub'@'<metricshub-address>';
```

MySQL lets any account read the status variables. `PROCESS` is needed to count the active sessions of all users, instead of those of the monitoring account alone. This privilege also shows the text of the statements that are running, but gives no access to the tables.

Allow port 3306 from MetricsHub, and check the account:

```bash
mysql -h <server> -u metricshub -p -e "SHOW GLOBAL STATUS LIKE 'Threads_connected'"
```

The tools that list the most expensive statements, the lock waits and the replication state also need `SELECT` on `performance_schema.*`. The one that stops a query or a session of another user needs `CONNECTION_ADMIN`.

## Limits and troubleshooting

- **Public Key Retrieval is not allowed**: MySQL accounts use the `caching_sha2_password` authentication by default, which expects a TLS connection. This error of the JDBC driver usually means that the server does not offer TLS. Enable TLS on the server or, on a trusted network only, set the JDBC URL yourself with `allowPublicKeyRetrieval=true`, for example `jdbc:mysql://db01.example.com:3306/?allowPublicKeyRetrieval=true`.
- **The number of tables is 0**: it is counted in the database set in the JDBC configuration, and only for the tables on which the account has a privilege.
