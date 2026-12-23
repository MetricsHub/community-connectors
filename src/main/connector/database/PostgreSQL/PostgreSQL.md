The **PostgreSQL** connector monitors [PostgreSQL](https://www.postgresql.org/) servers and each of their databases. MetricsHub connects with JDBC and queries the cumulative statistics views of PostgreSQL (`pg_stat_database`, `pg_stat_activity`, `pg_stat_replication` and others). It does not read your tables.

## What is monitored on PostgreSQL

- **Each database**: size, commits and rollbacks, deadlocks, rows read and changed, reads served from the shared buffers or not, active and idle connections
- **Sessions**: time spent running queries or idle in a transaction, and sessions that were abandoned, killed or ended by a fatal error
- **Connections** of the whole server, compared with `max_connections`
- **Checkpoints and background writer**: scheduled and requested checkpoints, time spent writing and synchronizing files. Many requested checkpoints often mean that `max_wal_size` is too small.
- **WAL**: volume generated, and how often the WAL buffers were full
- **Replication**: state of each connected standby, and its lag in time and in bytes. The subscribers of a logical replication are listed too, sometimes without their lag in time.
- **Locks** by table or index and by mode, only in the database that MetricsHub connects to (`postgres` by default)

Dead rows, vacuum, transaction ID wraparound, replication slots and costly queries are not collected periodically. The tools of the connector show them on demand (the costly queries only with the `pg_stat_statements` extension).

## Which PostgreSQL versions are supported?

PostgreSQL 17 and later, because the connector reads `pg_stat_checkpointer`, a view introduced in this version. On an earlier version, the connector is still activated, but the metrics of the server itself (connection limit, checkpoints, WAL, uptime) are missing.

## Create the PostgreSQL monitoring role

Create a role that belongs to `pg_monitor`, the predefined role for monitoring tools. It gives no access to the data of the tables, but shows the text of the queries of all users.

```sql
CREATE ROLE metricshub WITH LOGIN PASSWORD '<password>';
GRANT pg_monitor TO metricshub;
```

Then let the MetricsHub host connect: `listen_addresses` in `postgresql.conf`, a line for the role in `pg_hba.conf`, and port 5432. To check the access:

```bash
psql -h <server> -U metricshub -d postgres -c "SELECT * FROM pg_stat_checkpointer"
```

`pg_read_all_stats` alone is enough for the metrics. Without it, PostgreSQL hides the state of the sessions of other users and the lag of the standbys. The tools that cancel a query or terminate a session also need `pg_signal_backend`.

## Limits of the replication monitoring

- Only the server that sends the WAL knows its standbys: monitor the primary, and any standby that feeds other ones.
- PostgreSQL only lists the standbys that are connected. When one disconnects, its metrics stop, no failed state is reported, and the standby is removed after one hour.
- The standbys are told apart by their user, application name and address. When several standbys connect from the same address, or when the account cannot see the addresses, set a distinct `cluster_name` on each standby, or `application_name` in its `primary_conninfo`: by default, they are all named `walreceiver`.
