The **MariaDB** connector monitors [MariaDB Server](https://mariadb.org/) by connecting to it with JDBC and reading its status counters (`SHOW GLOBAL STATUS`). It reports the activity of the server, the efficiency of the InnoDB and Aria storage engines and, on the nodes of a Galera Cluster, whether the node is still part of the cluster and ready to serve queries.

## What is monitored on MariaDB

- **Connections**: open and active ones, the configured maximum, failed attempts, and clients that disconnected without closing their session
- **Queries**: total and slow queries, and statements by type (`SELECT`, `INSERT`, `COMMIT`, `ROLLBACK` and so on)
- **InnoDB**: buffer pool usage and hits, reads and writes on disk, pending I/O, rows read and changed, row lock waits
- **Aria**: page cache usage, hits, reads and writes
- **Table access**: temporary tables created in memory and on disk, table locks that had to wait, table cache, and *handler* operations, which reveal the full table scans
- **Binary log cache**: transactions that did not fit in memory
- **Galera Cluster**: cluster size, node outside of the primary component, node not ready or disconnected, time paused by flow control, send and receive queues
- **Server**: threads, network traffic and uptime

The counters are for the whole server, not for each database, table or user. Classic replication from a primary to its replicas is not collected periodically: only the `MariaDB_replicationStatus` tool shows its state, on demand.

## Which MariaDB versions are supported?

MariaDB Server 11.8, a long-term support release, and later. The connector does not check the version: it is activated on an older server too, where some counters may not exist.

For Oracle MySQL, use [MySQL](../MySQL/MySQL.md).

In a Galera Cluster, configure every node as a resource with its own address, not the address of the load balancer or of MaxScale. A node that is cut off from the others can only be seen by asking it directly.

## Create the MariaDB monitoring user

```sql
CREATE USER 'metricshub'@'<metricshub-address>' IDENTIFIED BY '<password>';
GRANT PROCESS ON *.* TO 'metricshub'@'<metricshub-address>';
```

The status counters need no privilege. `PROCESS` lets the user see the sessions of the others: without it, the number of active connections only includes the one of MetricsHub. It does not let the user read the tables, but the text of the running queries is visible.

The server must accept remote connections (`bind-address`), on port 3306 by default. To check the account from the MetricsHub host:

```bash
mariadb -h <server> -u metricshub -p -e "SHOW GLOBAL STATUS LIKE 'Threads_connected'"
```

Some tools need more:

- `REPLICA MONITOR` to show the state of the replication
- `CONNECTION ADMIN` to stop the queries or the sessions of other users
- `SELECT` on `performance_schema.*` to list the most expensive statements. This schema is off by default in MariaDB: it takes `performance_schema=ON` in the server configuration, and a restart.

## Limits

The number of tables is the one of the database set in the JDBC configuration, and only counts the tables on which the user has a privilege. Without a database, it is 0.
