The **Apache Cassandra** connector monitors the nodes of an [Apache Cassandra](https://cassandra.apache.org/) cluster through *Java Management Extensions* (JMX), the interface that `nodetool` also uses. It reports the requests that time out or fail for lack of replicas, the work that piles up on the node, and the nodes of the cluster that are unreachable. There is no agent to install next to Cassandra, and no CQL query is run.

## What is monitored on a Cassandra node

- **Requests**: number of reads and writes, timeouts, and *unavailable* errors, which mean that too few replicas were alive to satisfy the consistency level
- **Cluster membership**: number of live, unreachable, joining, leaving and moving nodes, as seen by the monitored node
- **Compactions** waiting to run, and **hints** written for the replicas that missed writes
- **Thread pools** that process requests: active, pending and blocked tasks
- **Caches** (key cache, row cache, counter cache and so on): capacity, hits and misses
- **Storage and memory**: size of the data on disk, bytes flushed, size of the memtables on and off the heap
- **Clients** connected with the native protocol, and uptime of the node

The figures are for the whole node, not for each keyspace or table. Request latencies, Java heap usage and garbage collection are not collected periodically. The `Cassandra_tableStats` tool shows the latencies, tombstones and size of each table on demand. For the disks and the CPU of the server, use [Linux System](../../system/Linux/Linux.md).

## Which Cassandra versions are supported?

Apache Cassandra 3.0 and later on Linux, and 3.x on Windows (Cassandra 4.0 removed the support of Windows). Managed services that do not give access to JMX are not covered.

## Open JMX on each Cassandra node

By default, Cassandra only accepts JMX connections from the node itself, on port 7199. To let MetricsHub connect:

1. In `cassandra-env.sh`, set `LOCAL_JMX` to `no`. This also turns JMX authentication on.
2. Add a dedicated user to the password file, `/etc/cassandra/jmxremote.password` by default. Only the account that runs Cassandra must be able to read this file.
3. To limit what this user can do, list it with the `readonly` access in the JMX access file, and set the path of this file with `com.sun.management.jmxremote.access.file`. The connector reads attributes and never calls an operation. Users of `nodetool` need `readwrite` in the same file.
4. Restart the node, and allow port 7199 from MetricsHub.

On Windows, `cassandra-env.ps1` replaces `cassandra-env.sh` and has no `LOCAL_JMX` setting: uncomment its remote JMX lines instead.

Since Cassandra 3.6, JMX can also rely on the roles of Cassandra. In this case, grant the role `SELECT` and `DESCRIBE` on `ALL MBEANS`. The Cassandra documentation describes [both methods](https://cassandra.apache.org/doc/latest/cassandra/managing/operating/security.html).

Configure each node as a resource of its own. Requests, compactions and thread pools are local to a node, and a node that is down can only be reported as unreachable by the others.

## Troubleshooting

- **Connection refused**: set the JMX port to 7199 in the resource. The default port of MetricsHub for JMX is 1099.
- **The connection starts, then times out**: the node may advertise an address that MetricsHub cannot reach, which is frequent with containers and NAT. Set `java.rmi.server.hostname` to a reachable name in `cassandra-env.sh`.
