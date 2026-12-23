The **ClickHouse** connector monitors [ClickHouse](https://clickhouse.com/) servers, the open-source column-oriented database for analytics. MetricsHub connects to each server with JDBC, over the HTTP interface of ClickHouse, and queries its `system` tables. It reports the health of the server, of its replicated and distributed tables, and of its disks.

## What is monitored on ClickHouse

- **Queries**: `SELECT`, `INSERT` and other queries, how many fail, and the time they take
- **Memory and connections**, compared with the limits set on the server
- **CPU**: time used, and time spent waiting for the CPU or the disks
- **Inserts** that ClickHouse delays or rejects, for example because a table has too many parts, and pending asynchronous inserts
- **Databases**: number of tables, and size of the data before compression
- **Tables** (*MergeTree* family): rows, size, number of parts, largest number of parts in a partition, and mutations that fail or do not finish
- **Replicated tables**: replicas that are read-only or have lost their Keeper session, replication lag, and operations of the queue that keep failing
- **Distributed tables**: data waiting to be sent to the shards, blocked destinations and broken files
- **Disks**: free space, and disks that are broken or read-only
- **Cluster replicas**: errors and slowdowns met by this server when it connects to the other ones
- **Caches, background pools and Keeper**: cache hits and misses, busy merge and fetch threads, Keeper errors and wait time

The `system` database is not detailed by table, and neither are the databases that map a remote MySQL, PostgreSQL or data lake. Individual queries are not listed. ClickHouse Keeper is only seen through the servers that use it.

## Which ClickHouse servers are supported?

ClickHouse Server 25.8 and later, self-managed. Configure one resource for each server, with its own address. A load balancer or the endpoint of a ClickHouse Cloud service does not work: each collection could reach a different server.

## Create the ClickHouse monitoring user

Create a user that can read the `system` tables, and see the names of the databases and tables without access to their data:

```sql
CREATE USER metricshub IDENTIFIED BY '<password>';
GRANT SHOW DATABASES, SHOW TABLES ON *.* TO metricshub;
GRANT SELECT ON system.build_options, SELECT ON system.metrics, SELECT ON system.events,
  SELECT ON system.asynchronous_metrics, SELECT ON system.server_settings,
  SELECT ON system.databases, SELECT ON system.tables, SELECT ON system.parts,
  SELECT ON system.replicas, SELECT ON system.replication_queue, SELECT ON system.disks,
  SELECT ON system.mutations, SELECT ON system.distribution_queue, SELECT ON system.clusters
  TO metricshub;
```

By default, ClickHouse only listens on `localhost`, until `listen_host` is set in its configuration. MetricsHub needs the HTTP port, 8123 by default. For HTTPS, specify the URL yourself, for example `jdbc:clickhouse:https://ch01.example.com:8443/default`.

## Limits and troubleshooting

- **Every query is refused**: the user has a profile with `readonly=1`, such as the stock `readonly` profile. The driver sets a time limit with each query, which this mode forbids. Use `readonly=2`.
- **Databases and tables are missing**: without `SHOW TABLES`, ClickHouse returns no row and no error.
- **Large clusters**: each server reports its own view of all the others. Monitoring the 20 servers of a cluster gives 380 cluster replicas.
