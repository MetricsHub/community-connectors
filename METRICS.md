# Metrics

This file is generated from the union of the Enterprise and Community connector metric catalogs, preserving **full attribute sets** for each metric line.

For each domain:

- **Standard OpenTelemetry**: vendor-neutral names/attributes.
- **Vendor-Specific**: lines containing vendor/technology namespaces (e.g., `netapp.*`, `dell.*`, `db.mysql.*`, `firewall.palo_alto.*`).

## hw (Hardware)

### Standard OpenTelemetry

- hw.battery.charge
- hw.battery.time_left
- hw.cpu.speed
- hw.cpu.speed.limit{limit_type="max"}
- hw.enclosure.energy
- hw.enclosure.power
- hw.energy{hw.type="cpu"}
- hw.energy{hw.type="gpu"}
- hw.energy{hw.type="other_device"}
- hw.errors{direction="receive",hw.type="network"}
- hw.errors{direction="transmit",hw.type="network"}
- hw.errors{hw.error.type="crc",hw.type="network"}
- hw.errors{hw.error.type="device_not_ready",hw.type="physical_disk"}
- hw.errors{hw.error.type="fcs",hw.type="network"}
- hw.errors{hw.error.type="hard",hw.type="physical_disk"}
- hw.errors{hw.error.type="illegal_request",hw.type="physical_disk"}
- hw.errors{hw.error.type="link",hw.type="network"}
- hw.errors{hw.error.type="media",hw.type="physical_disk"}
- hw.errors{hw.error.type="no_device",hw.type="physical_disk"}
- hw.errors{hw.error.type="recoverable",hw.type="physical_disk"}
- hw.errors{hw.error.type="signal_lost",hw.type="network"}
- hw.errors{hw.error.type="transport",hw.type="physical_disk"}
- hw.errors{hw.error.type="zero_buffer_credit",hw.type="network"}
- hw.errors{hw.type="memory"}
- hw.errors{hw.type="network"}
- hw.errors{hw.type="physical_disk"}
- hw.errors{hw.type="robotics"}
- hw.errors{hw.type="tape_drive"}
- hw.fan.speed
- hw.fan.speed.limit{limit_type="low.critical"}
- hw.fan.speed.limit{limit_type="low.degraded"}
- hw.fan.speed_ratio
- hw.fan.speed_ratio.limit{limit_type="low.critical"}
- hw.fan.speed_ratio.limit{limit_type="low.degraded"}
- hw.gpu.io{direction="receive"}
- hw.gpu.io{direction="transmit"}
- hw.gpu.memory.bandwidth
- hw.gpu.memory.limit
- hw.gpu.memory.utilization
- hw.gpu.speed
- hw.gpu.speed.limit{limit_type="high.critical"}
- hw.gpu.speed.limit{limit_type="high.degraded"}
- hw.gpu.speed.limit{limit_type="low.degraded"}
- hw.gpu.utilization
- hw.gpu.utilization{task="decoder"}
- hw.gpu.utilization{task="encoder"}
- hw.gpu.utilization{task="general"}
- hw.logical_disk.limit
- hw.logical_disk.usage{state="free"}
- hw.logical_disk.usage{state="used"}
- hw.lun.paths
- hw.lun.paths.limit{limit_type="low.degraded"}
- hw.memory.limit
- hw.network.bandwidth.limit
- hw.network.bandwidth.utilization{direction="receive"}
- hw.network.bandwidth.utilization{direction="transmit"}
- hw.network.bgp.adj.rib.prefixes
- hw.network.bgp.adj.rib.prefixes{direction="receive"}
- hw.network.bgp.adj.rib.prefixes{direction="transmit"}
- hw.network.bgp.peer.connection_state
- hw.network.bgp.peer.discontinuity.timestamp
- hw.network.bgp.peer.messages
- hw.network.bgp.peer.messages{direction="receive"}
- hw.network.bgp.peer.messages{direction="transmit"}
- hw.network.bgp.peer.status
- hw.network.bgp.prefixes
- hw.network.bgp.prefixes{direction="receive"}
- hw.network.bgp.prefixes{direction="transmit"}
- hw.network.dropped{network.io.direction="receive"}
- hw.network.dropped{network.io.direction="transmit"}
- hw.network.error_ratio{direction="receive"}
- hw.network.error_ratio{direction="transmit"}
- hw.network.full_duplex
- hw.network.io{direction="receive"}
- hw.network.io{direction="transmit"}
- hw.network.packets{direction="receive"}
- hw.network.packets{direction="transmit"}
- hw.network.up
- hw.other_device.uses
- hw.physical_disk.endurance_utilization{state="remaining"}
- hw.physical_disk.size
- hw.power.limit{hw.type="enclosure",limit_type="high.critical"}
- hw.power.limit{hw.type="gpu",limit_type="high.critical"}
- hw.power.limit{hw.type="gpu"}
- hw.power.limit{limit_type="high.critical"}
- hw.power.limit{limit_type="low.degraded"}
- hw.power_state{hw.type="blade"}
- hw.power_state{hw.type="enclosure"}
- hw.power_state{hw.type="vm"}
- hw.power_supply.limit
- hw.power_supply.power
- hw.power_supply.utilization
- hw.power{hw.type="cpu"}
- hw.power{hw.type="fan"}
- hw.power{hw.type="gpu"}
- hw.power{hw.type="other_device"}
- hw.robotics.moves
- hw.status
- hw.status{hw.type="battery"}
- hw.status{hw.type="blade"}
- hw.status{hw.type="controller"}
- hw.status{hw.type="cpu",state="predicted_failure"}
- hw.status{hw.type="cpu"}
- hw.status{hw.type="disk_controller"}
- hw.status{hw.type="enclosure",state="open"}
- hw.status{hw.type="enclosure"}
- hw.status{hw.type="fan"}
- hw.status{hw.type="gpu"}
- hw.status{hw.type="lb_server"}
- hw.status{hw.type="lbvserver_service_binding"}
- hw.status{hw.type="led"}
- hw.status{hw.type="logical_disk"}
- hw.status{hw.type="lun"}
- hw.status{hw.type="manager"}
- hw.status{hw.type="memory",state="predicted_failure"}
- hw.status{hw.type="memory"}
- hw.status{hw.type="network"}
- hw.status{hw.type="other_device"}
- hw.status{hw.type="physical_disk",state="predicted_failure"}
- hw.status{hw.type="physical_disk",state="spare"}
- hw.status{hw.type="physical_disk"}
- hw.status{hw.type="power_supply"}
- hw.status{hw.type="robotics"}
- hw.status{hw.type="service"}
- hw.status{hw.type="tape_drive",state="needs_cleaning"}
- hw.status{hw.type="tape_drive"}
- hw.status{hw.type="temperature"}
- hw.status{hw.type="voltage"}
- hw.tape_drive.operations{type="mount"}
- hw.temperature
- hw.temperature.limit{limit_type="high.critical"}
- hw.temperature.limit{limit_type="high.degraded"}
- hw.temperature.limit{limit_type="low.critical"}
- hw.temperature.limit{limit_type="low.degraded"}
- hw.vm.power_ratio
- hw.voltage
- hw.voltage.limit{limit_type="high.critical"}
- hw.voltage.limit{limit_type="low.critical"}
- hw.voltage.limit{limit_type="low.degraded"}

### Vendor-Specific

- hw.status{dell.storage.type="director",hw.type="controller"}
- hw.status{hw.type="controller",netapp.storage.type="node",state="present"}
- hw.status{hw.type="controller",netapp.storage.type="node"}

## system (Operating System)

### Standard OpenTelemetry

- system.cpu.frequency
- system.cpu.logical.count
- system.cpu.physical.count
- system.cpu.time{system.cpu.state="idle"}
- system.cpu.time{system.cpu.state="io_wait"}
- system.cpu.time{system.cpu.state="iowait"}
- system.cpu.time{system.cpu.state="nice"}
- system.cpu.time{system.cpu.state="system"}
- system.cpu.time{system.cpu.state="user"}
- system.cpu.utilization
- system.cpu.utilization{storage.type="controller"}
- system.cpu.utilization{system.cpu.state="idle"}
- system.cpu.utilization{system.cpu.state="io_wait"}
- system.cpu.utilization{system.cpu.state="iowait"}
- system.cpu.utilization{system.cpu.state="nice"}
- system.cpu.utilization{system.cpu.state="system"}
- system.cpu.utilization{system.cpu.state="user"}
- system.disk.io
- system.disk.io_time
- system.disk.io{disk.io.direction="read"}
- system.disk.io{disk.io.direction="write"}
- system.disk.limit
- system.disk.merged{disk.io.direction="read"}
- system.disk.merged{disk.io.direction="write"}
- system.disk.operation_time{disk.io.direction="read"}
- system.disk.operation_time{disk.io.direction="write"}
- system.disk.operations{disk.io.direction="read"}
- system.disk.operations{disk.io.direction="write"}
- system.file.atime
- system.file.ctime
- system.file.keywords
- system.file.lines
- system.file.mtime
- system.file.size
- system.filesystem.limit
- system.filesystem.usage{system.filesystem.state="free"}
- system.filesystem.usage{system.filesystem.state="reserved"}
- system.filesystem.usage{system.filesystem.state="used"}
- system.filesystem.utilization{system.filesystem.state="free"}
- system.filesystem.utilization{system.filesystem.state="reserved"}
- system.filesystem.utilization{system.filesystem.state="used"}
- system.memory.limit
- system.memory.limit{system.memory.state="cached"}
- system.memory.usage
- system.memory.usage{system.memory.state="buffers"}
- system.memory.usage{system.memory.state="cached"}
- system.memory.usage{system.memory.state="free"}
- system.memory.usage{system.memory.state="used"}
- system.memory.utilization
- system.memory.utilization{system.memory.state="buffers"}
- system.memory.utilization{system.memory.state="cached"}
- system.memory.utilization{system.memory.state="free"}
- system.memory.utilization{system.memory.state="used"}
- system.network.bandwidth.limit
- system.network.connections{network.connection.state="flushed",network.transport="tcp"}
- system.network.connections{network.connection.state="opened",network.io.direction="receive",network.transport="tcp"}
- system.network.connections{network.connection.state="opened",network.io.direction="transmit",network.transport="tcp"}
- system.network.connections{network.connection.state="pending",network.transport="tcp"}
- system.network.dropped{network.io.direction="receive"}
- system.network.dropped{network.io.direction="transmit"}
- system.network.errors{network.io.direction="receive"}
- system.network.errors{network.io.direction="transmit"}
- system.network.io{network.io.direction="receive"}
- system.network.io{network.io.direction="transmit"}
- system.network.packets{network.io.direction="receive"}
- system.network.packets{network.io.direction="transmit"}
- system.paging.faults{system.paging.type="major"}
- system.paging.faults{system.paging.type="minor"}
- system.paging.operations{system.paging.direction="in"}
- system.paging.operations{system.paging.direction="out"}
- system.paging.usage{system.paging.state="free"}
- system.paging.usage{system.paging.state="used"}
- system.paging.utilization{system.paging.state="free"}
- system.paging.utilization{system.paging.state="used"}
- system.processes.count
- system.processes.created
- system.service.status
- system.service.status{state="active"}
- system.service.status{state="loaded"}
- system.uptime

### Vendor-Specific

- system.cpu.utilization{netapp.storage.type="node",storage.type="controller"}
- system.memory.limit{netapp.storage.type="node",storage.type="controller"}

## process (Process-Level)

### Standard OpenTelemetry

- process.cpu.time
- process.cpu.utilization
- process.disk.io{disk.io.direction="read"}
- process.disk.io{disk.io.direction="write"}
- process.disk.operations{disk.io.direction="read"}
- process.disk.operations{disk.io.direction="write"}
- process.handle.count
- process.memory.usage
- process.memory.utilization
- process.memory.virtual
- process.paging.faults
- process.thread.count
- process.time

### Vendor-Specific

_None_

## db (Database)

### Standard OpenTelemetry

- db.server.cache.io{db.cache.state="hit",db.io.direction="read"}
- db.server.cache.io{db.cache.state="hit",db.io.direction="write"}
- db.server.cache.io{db.cache.state="miss",db.io.direction="read"}
- db.server.cache.io{db.cache.state="miss",db.io.direction="write"}
- db.server.cache.queries
- db.server.commits
- db.server.connections
- db.server.connections.limit
- db.server.connections{db.connection.state="success"}
- db.server.connections{db.connection.state="aborted",error.type="client_disconnected"}
- db.server.connections{db.connection.state="aborted",error.type="failed_attempt"}
- db.server.current_connections
- db.server.current_connections{db.connection.state="active"}
- db.server.current_connections{db.connection.state="idle"}
- db.server.current_connections{db.connection.state="running"}
- db.server.current_locks
- db.server.enqueue_timeouts
- db.server.errors
- db.server.errors{error.type="deadlocks"}
- db.server.errors{error.type="exchange_deadlocks"}
- db.server.files{db.file.state="open"}
- db.server.io{db.io.direction="receive"}
- db.server.io{db.io.direction="transmit"}
- db.server.lock.timeouts
- db.server.lock_waits
- db.server.locks
- db.server.logons
- db.server.operation_time{db.operation.type="sql"}
- db.server.operations{db.io.direction="read"}
- db.server.operations{db.io.direction="write"}
- db.server.pending_operations{db.operation.type="compaction"}
- db.server.queries
- db.server.queries{db.mssql.query.state="compiled"}
- db.server.queries{db.mssql.query.state="executed"}
- db.server.queries{db.mssql.query.state="recompiled"}
- db.server.queries{db.query.state="failed",error.type="set_timeout_failed"}
- db.server.queries{db.query.state="failed",error.type="timeout"}
- db.server.queries{db.query.state="normal"}
- db.server.queries{db.query.state="slow"}
- db.server.rollbacks
- db.server.row_lock.current_waits
- db.server.row_lock.waits
- db.server.row_lock.timeouts
- db.server.row_operations{db.row_operation.type="delete"}
- db.server.row_operations{db.row_operation.type="insert"}
- db.server.row_operations{db.row_operation.type="read"}
- db.server.row_operations{db.row_operation.type="update"}
- db.server.sessions
- db.server.size
- db.server.storage.encrypted{db.storage.type="space"}
- db.server.storage.files{db.file.state="open"}
- db.server.storage.io{db.io.direction="read"}
- db.server.storage.io{db.io.direction="read",db.storage.type="chunk"}
- db.server.storage.io{db.io.direction="write"}
- db.server.storage.io{db.io.direction="write",db.storage.type="chunk"}
- db.server.storage.io_time{db.io.direction="read",db.operation.state="wait"}
- db.server.storage.io_time{db.io.direction="write",db.operation.state="wait"}
- db.server.storage.limit{db.storage.type="chunk"}
- db.server.storage.limit{db.storage.type="space"}
- db.server.storage.mirrored{db.storage.type="chunk"}
- db.server.storage.mirrored{db.storage.type="space"}
- db.server.storage.operations{db.io.direction="read"}
- db.server.storage.operations{db.io.direction="read",db.storage.type="chunk"}
- db.server.storage.operations{db.io.direction="write"}
- db.server.storage.operations{db.io.direction="write",db.storage.type="chunk"}
- db.server.storage.size
- db.server.storage.status{db.storage.chunk.role="mirror",db.storage.type="chunk"}
- db.server.storage.status{db.storage.chunk.role="primary",db.storage.type="chunk"}
- db.server.storage.status{db.storage.type="space"}
- db.server.storage.usage{db.storage.state="free",db.storage.type="chunk"}
- db.server.storage.usage{db.storage.state="free",db.storage.type="space"}
- db.server.storage.usage{db.storage.state="used",db.storage.type="chunk"}
- db.server.storage.usage{db.storage.state="used",db.storage.type="space"}
- db.server.tables
- db.server.threads
- db.server.threads{db.thread.state="active"}
- db.server.threads{db.thread.state="blocked"}
- db.server.threads{db.thread.state="cached"}
- db.server.threads{db.thread.state="connected"}
- db.server.threads{db.thread.state="created"}
- db.server.threads{db.thread.state="pending"}
- db.server.threads{db.thread.state="running"}
- db.server.threads{db.thread.state="waiting"}
- db.server.uptime
- db.server.user.commits
- db.server.user.rollbacks

### Vendor-Specific

- db.server.cache.io{db.io.direction="read", db.cache.state="hit", db.postgresql.cache.type="shared_buffer"}
- db.server.cache.io{db.io.direction="read", db.cache.state="miss", db.postgresql.cache.type="shared_buffer"}
- db.server.cache.operations{db.cache.state="hit", db.cache.type="buffer_cache",db.io.direction="read"}
- db.server.cache.operations{db.cache.state="hit", db.cache.type="library_cache",db.io.direction="read"}
- db.server.cache.operations{db.cache.state="hit", db.io.direction="read", db.mariadb.engine="aria"}
- db.server.cache.operations{db.cache.state="hit", db.io.direction="read", db.mariadb.engine="innodb"}
- db.server.cache.operations{db.cache.state="hit", db.io.direction="read", db.mysql.engine="innodb"}
- db.server.cache.operations{db.cache.state="hit", db.io.direction="read"}
- db.server.cache.operations{db.cache.state="hit", db.io.direction="read_sort"}
- db.server.cache.operations{db.cache.state="hit", db.io.direction="write"}
- db.server.cache.operations{db.cache.state="hit", db.mariadb.cache.type="binlog_statement"}
- db.server.cache.operations{db.cache.state="hit"}
- db.server.cache.operations{db.cache.state="miss", db.cache.type="buffer_cache",db.io.direction="read"}
- db.server.cache.operations{db.cache.state="miss", db.cache.type="library_cache",db.io.direction="read"}
- db.server.cache.operations{db.cache.state="miss", db.io.direction="read", db.mariadb.engine="aria"}
- db.server.cache.operations{db.cache.state="miss", db.io.direction="read", db.mariadb.engine="innodb"}
- db.server.cache.operations{db.cache.state="miss", db.io.direction="read", db.mysql.engine="innodb"}
- db.server.cache.operations{db.cache.state="miss", db.io.direction="read"}
- db.server.cache.operations{db.cache.state="miss", db.io.direction="read_sort"}
- db.server.cache.operations{db.cache.state="miss", db.io.direction="write"}
- db.server.cache.operations{db.cache.state="miss", db.mariadb.cache.type="binlog"}
- db.server.cache.operations{db.cache.state="miss", db.mariadb.cache.type="binlog_statement"}
- db.server.cache.operations{db.cache.state="miss"}
- db.server.cache.operations{db.io.direction="write", db.cache.state="miss", db.postgresql.cache.type="wal_buffer"}
- db.server.cache.operations{db.io.direction="write", db.mariadb.engine="aria"}
- db.server.cache.operations{db.io.direction="write", db.mariadb.engine="innodb"}
- db.server.cache.operations{db.io.direction="write", db.mysql.engine="innodb"}
- db.server.cache.read_ahead.operations{db.cache.read_ahead.state="random", db.mariadb.engine="innodb"}
- db.server.cache.read_ahead.operations{db.cache.read_ahead.state="random", db.mysql.engine="innodb"}
- db.server.cache.read_ahead{db.mariadb.engine="innodb"}
- db.server.cache.read_ahead{db.mysql.engine="innodb"}
- db.server.cache.read_head.evicted{db.mariadb.engine="innodb"}
- db.server.cache.read_head.evicted{db.mysql.engine="innodb"}
- db.server.cache.requests{db.cache.request.type="flushed", db.mariadb.engine="innodb"}
- db.server.cache.requests{db.cache.request.type="flushed", db.mysql.engine="innodb"}
- db.server.cache.size{db.postgresql.cache.type="shared_buffer"}
- db.server.cache.usage{db.cache.state="data_clean", db.mariadb.engine="aria"}
- db.server.cache.usage{db.cache.state="data_clean", db.mariadb.engine="innodb"}
- db.server.cache.usage{db.cache.state="data_clean", db.mysql.engine="innodb"}
- db.server.cache.usage{db.cache.state="data_dirty", db.mariadb.engine="aria"}
- db.server.cache.usage{db.cache.state="data_dirty", db.mariadb.engine="innodb"}
- db.server.cache.usage{db.cache.state="data_dirty", db.mysql.engine="innodb"}
- db.server.cache.usage{db.cache.state="free", db.mariadb.engine="aria"}
- db.server.cache.usage{db.cache.state="free", db.mariadb.engine="innodb"}
- db.server.cache.usage{db.cache.state="free", db.mysql.engine="innodb"}
- db.server.cache.usage{db.cache.state="off_heap", db.cassandra.cache.type="memtable"}
- db.server.cache.usage{db.cache.state="on_heap", db.cassandra.cache.type="memtable"}
- db.server.cassandra.hints
- db.server.cassandra.nodes
- db.server.cassandra.nodes{db.node.state="joining"}
- db.server.cassandra.nodes{db.node.state="leaving"}
- db.server.cassandra.nodes{db.node.state="live"}
- db.server.cassandra.nodes{db.node.state="moving"}
- db.server.cassandra.nodes{db.node.state="unreachable"}
- db.server.cpu.time
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_account_insert"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_condition_instrument"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_digest_instance"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_file_handle"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_file_instance"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_file_instrument"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_hosts_insert"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_index_statistic"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_locker"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_memory_instrument"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_metadata_lock"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_mutex_instance"}
- db.server.errors{db.mariadb.engine="performance_schema",error.type="lost_mutex_instrument"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_account_insert"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_condition_instrument"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_digest_instance"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_file_handle"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_file_instance"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_file_instrument"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_hosts_insert"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_index_statistic"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_locker"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_memory_instrument"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_metadata_lock"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_mutex_instance"}
- db.server.errors{db.mysql.engine="performance_schema",error.type="lost_mutex_instrument"}
- db.server.errors{error.type="read_timeout"}
- db.server.errors{error.type="read_unavailable"}
- db.server.errors{error.type="session_abandoned"}
- db.server.errors{error.type="session_fatal_error"}
- db.server.errors{error.type="session_killed"}
- db.server.errors{error.type="write_timeout"}
- db.server.errors{error.type="write_unavailable"}
- db.server.files{db.file.state="open", db.mariadb.engine="innodb"}
- db.server.files{db.file.state="open", db.mysql.engine="innodb"}
- db.server.informix.virtual_processor.time
- db.server.informix.virtual_processor.time{db.cpu.state="system"}
- db.server.informix.virtual_processor.time{db.cpu.state="user"}
- db.server.informix.virtual_processors
- db.server.mariadb.cache.operations{db.cache.state="hit", db.mariadb.cache.type="binlog"}
- db.server.mariadb.commands
- db.server.mariadb.commands{db.mariadb.command.type="begin"}
- db.server.mariadb.commands{db.mariadb.command.type="close_statement"}
- db.server.mariadb.commands{db.mariadb.command.type="commit"}
- db.server.mariadb.commands{db.mariadb.command.type="delete"}
- db.server.mariadb.commands{db.mariadb.command.type="execute_statement"}
- db.server.mariadb.commands{db.mariadb.command.type="insert"}
- db.server.mariadb.commands{db.mariadb.command.type="insert_select"}
- db.server.mariadb.commands{db.mariadb.command.type="prepare_statement"}
- db.server.mariadb.commands{db.mariadb.command.type="replace"}
- db.server.mariadb.commands{db.mariadb.command.type="reprepare_statement"}
- db.server.mariadb.commands{db.mariadb.command.type="rollback"}
- db.server.mariadb.commands{db.mariadb.command.type="rollback_to_savepoint"}
- db.server.mariadb.commands{db.mariadb.command.type="savepoint"}
- db.server.mariadb.commands{db.mariadb.command.type="select"}
- db.server.mariadb.commands{db.mariadb.command.type="update"}
- db.server.mariadb.doublewrite_buffer.operations
- db.server.mariadb.doublewrite_buffer.operations{db.mariadb.engine="innodb"}
- db.server.mariadb.doublewrite_buffer.usage
- db.server.mariadb.doublewrite_buffer.usage{db.mariadb.engine="innodb"}
- db.server.mariadb.galera_cluster.nodes
- db.server.mariadb.galera_replication.flow_control.utilisation
- db.server.mariadb.galera_replication.parallel_transactions.limit
- db.server.mariadb.galera_replication.queue_size
- db.server.mariadb.galera_replication.queue_size{db.server.write_sets="receive"}
- db.server.mariadb.galera_replication.queue_size{db.server.write_sets="send"}
- db.server.mariadb.galera_replication.status
- db.server.mariadb.galera_replication.up
- db.server.mariadb.handlers
- db.server.mariadb.handlers{db.mariadb.handler.type="commit"}
- db.server.mariadb.handlers{db.mariadb.handler.type="delete"}
- db.server.mariadb.handlers{db.mariadb.handler.type="discover"}
- db.server.mariadb.handlers{db.mariadb.handler.type="external_lock"}
- db.server.mariadb.handlers{db.mariadb.handler.type="icp_attempts"}
- db.server.mariadb.handlers{db.mariadb.handler.type="icp_match"}
- db.server.mariadb.handlers{db.mariadb.handler.type="multi_range_read_init"}
- db.server.mariadb.handlers{db.mariadb.handler.type="multi_range_read_key_refills"}
- db.server.mariadb.handlers{db.mariadb.handler.type="multi_range_read_rowid_refills"}
- db.server.mariadb.handlers{db.mariadb.handler.type="prepare"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_random"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_random_next"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_first"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_key"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_last"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_next"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_previous"}
- db.server.mariadb.handlers{db.mariadb.handler.type="read_random_deleted"}
- db.server.mariadb.handlers{db.mariadb.handler.type="rollback"}
- db.server.mariadb.handlers{db.mariadb.handler.type="savepoint"}
- db.server.mariadb.handlers{db.mariadb.handler.type="savepoint_rollback"}
- db.server.mariadb.handlers{db.mariadb.handler.type="tmp_delete"}
- db.server.mariadb.handlers{db.mariadb.handler.type="tmp_update"}
- db.server.mariadb.handlers{db.mariadb.handler.type="tmp_write"}
- db.server.mariadb.handlers{db.mariadb.handler.type="update"}
- db.server.mariadb.handlers{db.mariadb.handler.type="write"}
- db.server.mariadb.replication.galera_cluster.status
- db.server.mssql.memory_clerk
- db.server.mssql.memory_clerk{db.memory_clerk.type="other"}
- db.server.mssql.memory_clerk{db.memory_clerk.type="sql_buffer_pool"}
- db.server.mssql.memory_clerk{db.memory_clerk.type="sql_connection"}
- db.server.mssql.memory_clerk{db.memory_clerk.type="sql_general"}
- db.server.mssql.memory_clerk{db.memory_clerk.type="sql_optimizer"}
- db.server.mysql.doublewrite_buffer.operations
- db.server.mysql.doublewrite_buffer.operations{db.mysql.engine="innodb"}
- db.server.mysql.doublewrite_buffer.usage
- db.server.mysql.doublewrite_buffer.usage{db.mysql.engine="innodb"}
- db.server.oracle.cache.io
- db.server.oracle.cache.io{db.cache.type="global_cache",db.io.direction="read_consistent"}
- db.server.oracle.cache.memory.limit
- db.server.oracle.cache.memory.limit{db.cache.type="shared_pool"}
- db.server.oracle.cache.memory.usage
- db.server.oracle.cache.memory.usage{db.cache.type="shared_pool",db.memory.state="free"}
- db.server.oracle.cache.memory.usage{db.cache.type="shared_pool",db.memory.state="used"}
- db.server.oracle.cache.session_cursor.ratio
- db.server.oracle.enqueue_timeouts
- db.server.oracle.hard_parses
- db.server.oracle.long_table_scans
- db.server.oracle.memory.limit
- db.server.oracle.memory.limit{db.memory.type="pga"}
- db.server.oracle.memory.usage
- db.server.oracle.memory.usage{db.memory.state="free",db.memory.type="pga"}
- db.server.oracle.memory.usage{db.memory.state="used",db.memory.type="pga"}
- db.server.oracle.resource.limit
- db.server.oracle.resource.limit{limit_type="hard"}
- db.server.oracle.resource.limit{limit_type="soft"}
- db.server.oracle.resource.usage
- db.server.oracle.sub_cache.buffers
- db.server.oracle.sub_cache.buffers{db.sub_cache.name="default",db.cache.type="buffer_cache"}
- db.server.oracle.sub_cache.size
- db.server.oracle.sub_cache.size{db.sub_cache.name="default",db.cache.type="buffer_cache"}
- db.server.oracle.tablespace.limit
- db.server.oracle.tablespace.usage
- db.server.oracle.tablespace.usage{db.space.state="free"}
- db.server.oracle.tablespace.usage{db.space.state="used"}
- db.server.page.size{db.mariadb.engine="innodb"}
- db.server.page.size{db.mysql.engine="innodb"}
- db.server.pending_operations{db.io.direction="read", db.mariadb.engine="innodb"}
- db.server.pending_operations{db.io.direction="read", db.mysql.engine="innodb"}
- db.server.pending_operations{db.io.direction="write", db.mariadb.engine="innodb"}
- db.server.pending_operations{db.io.direction="write", db.mysql.engine="innodb"}
- db.server.postgresql.bgwriter.buffers
- db.server.postgresql.bgwriter.buffers{db.buffer.state="allocated"}
- db.server.postgresql.bgwriter.buffers{db.buffer.state="clean"}
- db.server.postgresql.bgwriter.clean_stops
- db.server.postgresql.checkpointer.buffers
- db.server.postgresql.checkpointer.operations
- db.server.postgresql.checkpointer.operations{db.operation.trigger_type="requested"}
- db.server.postgresql.checkpointer.operations{db.operation.trigger_type="scheduled"}
- db.server.postgresql.checkpointer.sync_time
- db.server.postgresql.checkpointer.write_time
- db.server.postgresql.index.row_operations
- db.server.postgresql.index.row_operations{db.row_operation.type="fetch"}
- db.server.postgresql.replication.flush_lag.time
- db.server.postgresql.replication.lag
- db.server.postgresql.replication.replay_lag.time
- db.server.postgresql.replication.status
- db.server.postgresql.replication.write_lag.time
- db.server.postgresql.session_time
- db.server.postgresql.transaction_time
- db.server.postgresql.transaction_time{db.transaction.state="idle"}
- db.server.postgresql.wal.io
- db.server.postgresql.wal.io{db.io.direction="write"}
- db.server.row_lock.current_waits{db.mariadb.engine="innodb"}
- db.server.row_lock.current_waits{db.mysql.engine="innodb"}
- db.server.row_lock.time{db.mariadb.engine="innodb"}
- db.server.row_lock.time{db.mysql.engine="innodb"}
- db.server.row_lock.waits{db.mariadb.engine="innodb"}
- db.server.row_lock.waits{db.mysql.engine="innodb"}
- db.server.row_operations{db.row_operation.type="delete", db.mariadb.engine="innodb"}
- db.server.row_operations{db.row_operation.type="delete", db.mysql.engine="innodb"}
- db.server.row_operations{db.row_operation.type="insert", db.mariadb.engine="innodb"}
- db.server.row_operations{db.row_operation.type="insert", db.mysql.engine="innodb"}
- db.server.row_operations{db.row_operation.type="read", db.mariadb.engine="innodb"}
- db.server.row_operations{db.row_operation.type="read", db.mysql.engine="innodb"}
- db.server.row_operations{db.row_operation.type="update", db.mariadb.engine="innodb"}
- db.server.row_operations{db.row_operation.type="update", db.mysql.engine="innodb"}
- db.server.storage.io{db.io.direction="read", db.mariadb.engine="innodb"}
- db.server.storage.io{db.io.direction="read", db.mysql.engine="innodb"}
- db.server.storage.io{db.io.direction="write", db.mariadb.engine="aria"}
- db.server.storage.io{db.io.direction="write", db.mariadb.engine="innodb"}
- db.server.storage.io{db.io.direction="write", db.mysql.engine="innodb"}
- db.server.storage.operations{db.io.direction="read", db.mariadb.engine="innodb"}
- db.server.storage.operations{db.io.direction="read", db.mysql.engine="innodb"}
- db.server.storage.operations{db.io.direction="write", db.mariadb.engine="innodb"}
- db.server.storage.operations{db.io.direction="write", db.mysql.engine="innodb"}
- db.server.table_cache.operations{db.cache.state="hit"}
- db.server.table_cache.operations{db.cache.state="miss"}
- db.server.table_cache.operations{db.cache.state="overflow"}
- db.server.table_locks{db.lock.state="immediate"}
- db.server.table_locks{db.lock.state="waited"}
- db.server.temp_tables{db.temp_table.storage="disk"}
- db.server.temp_tables{db.temp_table.storage="memory"}

## storage (Storage Systems)

### Standard OpenTelemetry

- storage.io{storage.io.direction="read",storage.type="file_system"}
- storage.io{storage.io.direction="read",storage.type="network"}
- storage.io{storage.io.direction="read",storage.type="physical_disk"}
- storage.io{storage.io.direction="read",storage.type="pool"}
- storage.io{storage.io.direction="read",storage.type="storage_system"}
- storage.io{storage.io.direction="read",storage.type="volume"}
- storage.io{storage.io.direction="write",storage.type="file_system"}
- storage.io{storage.io.direction="write",storage.type="network"}
- storage.io{storage.io.direction="write",storage.type="physical_disk"}
- storage.io{storage.io.direction="write",storage.type="pool"}
- storage.io{storage.io.direction="write",storage.type="storage_system"}
- storage.io{storage.io.direction="write",storage.type="volume"}
- storage.io{storage.type="physical_disk"}
- storage.latency{storage.type="volume"}
- storage.limit{limit_type="quota_hard",storage.type="file_system"}
- storage.limit{limit_type="quota_soft",storage.type="file_system"}
- storage.limit{storage.type="pool"}
- storage.limit{storage.type="storage_system"}
- storage.limit{storage.type="volume"}
- storage.operation_time{storage.io.direction="read",storage.type="controller"}
- storage.operation_time{storage.io.direction="read",storage.type="file_system"}
- storage.operation_time{storage.io.direction="read",storage.type="network"}
- storage.operation_time{storage.io.direction="read",storage.type="physical_disk"}
- storage.operation_time{storage.io.direction="read",storage.type="pool"}
- storage.operation_time{storage.io.direction="read",storage.type="storage_system"}
- storage.operation_time{storage.io.direction="read",storage.type="volume"}
- storage.operation_time{storage.io.direction="write",storage.type="controller"}
- storage.operation_time{storage.io.direction="write",storage.type="file_system"}
- storage.operation_time{storage.io.direction="write",storage.type="network"}
- storage.operation_time{storage.io.direction="write",storage.type="physical_disk"}
- storage.operation_time{storage.io.direction="write",storage.type="pool"}
- storage.operation_time{storage.io.direction="write",storage.type="storage_system"}
- storage.operation_time{storage.io.direction="write",storage.type="volume"}
- storage.operation_time{storage.type="physical_disk"}
- storage.operations{storage.io.direction="read",storage.type="controller"}
- storage.operations{storage.io.direction="read",storage.type="file_system"}
- storage.operations{storage.io.direction="read",storage.type="network"}
- storage.operations{storage.io.direction="read",storage.type="physical_disk"}
- storage.operations{storage.io.direction="read",storage.type="pool"}
- storage.operations{storage.io.direction="read",storage.type="storage_system"}
- storage.operations{storage.io.direction="read",storage.type="volume"}
- storage.operations{storage.io.direction="write",storage.type="controller"}
- storage.operations{storage.io.direction="write",storage.type="file_system"}
- storage.operations{storage.io.direction="write",storage.type="network"}
- storage.operations{storage.io.direction="write",storage.type="physical_disk"}
- storage.operations{storage.io.direction="write",storage.type="pool"}
- storage.operations{storage.io.direction="write",storage.type="storage_system"}
- storage.operations{storage.io.direction="write",storage.type="volume"}
- storage.operations{storage.type="physical_disk"}
- storage.provisioning{storage.provisioning.state="configured",storage.type="pool"}
- storage.provisioning{storage.provisioning.state="configured",storage.type="storage_system"}
- storage.provisioning{storage.provisioning.state="configured"}
- storage.provisioning{storage.provisioning.state="oversubscribed",storage.type="pool"}
- storage.provisioning{storage.provisioning.state="subscribed",storage.type="pool"}
- storage.provisioning{storage.provisioning.state="subscribed",storage.type="storage_system"}
- storage.provisioning{storage.provisioning.state="subscribed"}
- storage.size{storage.type="file_system"}
- storage.size{storage.type="physical_disk"}
- storage.size{storage.type="pool"}
- storage.size{storage.type="storage_system"}
- storage.status
- storage.status{storage.type="pool"}
- storage.status{storage.type="storage_system"}
- storage.status{storage.type="volume"}
- storage.usage{limit_type="quota_hard",storage.type="file_system"}
- storage.usage{limit_type="quota_soft",storage.type="file_system"}
- storage.usage{storage.provisioning.state="free",storage.type="file_system"}
- storage.usage{storage.provisioning.state="free",storage.type="physical_disk"}
- storage.usage{storage.provisioning.state="free",storage.type="pool"}
- storage.usage{storage.provisioning.state="free",storage.type="storage_system"}
- storage.usage{storage.provisioning.state="free",storage.type="volume"}
- storage.usage{storage.provisioning.state="free_for_pools",storage.type="storage_system"}
- storage.usage{storage.provisioning.state="free_in_pools",storage.type="storage_system"}
- storage.usage{storage.provisioning.state="used",storage.type="file_system"}
- storage.usage{storage.provisioning.state="used",storage.type="physical_disk"}
- storage.usage{storage.provisioning.state="used",storage.type="pool"}
- storage.usage{storage.provisioning.state="used",storage.type="storage_system"}
- storage.usage{storage.provisioning.state="used",storage.type="volume"}

### Vendor-Specific

- storage.io{netapp.storage.type="aggregate",storage.io.direction="read",storage.type="pool"}
- storage.io{netapp.storage.type="aggregate",storage.io.direction="write",storage.type="pool"}
- storage.io{netapp.storage.type="cluster",storage.io.direction="read",storage.type="storage_system"}
- storage.io{netapp.storage.type="cluster",storage.io.direction="write",storage.type="storage_system"}
- storage.io{netapp.storage.type="lun",storage.io.direction="read",storage.type="volume"}
- storage.io{netapp.storage.type="lun",storage.io.direction="write",storage.type="volume"}
- storage.io{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="cifs",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="fcp",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="iscsi",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="nfs_v3",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="nfs_v4",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="nfs_v41",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="cifs",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="fcp",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="iscsi",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="nfs_v3",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="nfs_v4",storage.type="filer"}
- storage.io{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="nfs_v41",storage.type="filer"}
- storage.io{netapp.storage.type="volume",storage.io.direction="read",storage.type="filesystem"}
- storage.io{netapp.storage.type="volume",storage.io.direction="write",storage.type="filesystem"}
- storage.latency{netapp.storage.type="svm",storage.protocol="cifs",storage.type="filer"}
- storage.latency{netapp.storage.type="svm",storage.protocol="fcp",storage.type="filer"}
- storage.latency{netapp.storage.type="svm",storage.protocol="iscsi",storage.type="filer"}
- storage.latency{netapp.storage.type="svm",storage.protocol="nfs_v3",storage.type="filer"}
- storage.latency{netapp.storage.type="svm",storage.protocol="nfs_v4",storage.type="filer"}
- storage.latency{netapp.storage.type="svm",storage.protocol="nfs_v41",storage.type="filer"}
- storage.latency{netapp.storage.type="volume",storage.type="filesystem"}
- storage.limit{netapp.storage.type="aggregate",storage.type="pool"}
- storage.limit{netapp.storage.type="cluster",storage.type="storage_system"}
- storage.limit{netapp.storage.type="lun",storage.type="volume"}
- storage.limit{netapp.storage.type="volume",storage.type="filesystem"}
- storage.netapp.svm.state
- storage.operation_time{netapp.storage.type="cluster",storage.io.direction="read",storage.type="storage_system"}
- storage.operation_time{netapp.storage.type="cluster",storage.io.direction="write",storage.type="storage_system"}
- storage.operation_time{netapp.storage.type="lun",storage.io.direction="read",storage.type="volume"}
- storage.operation_time{netapp.storage.type="lun",storage.io.direction="write",storage.type="volume"}
- storage.operation_time{netapp.storage.type="volume",storage.io.direction="read",storage.type="filesystem"}
- storage.operation_time{netapp.storage.type="volume",storage.io.direction="write",storage.type="filesystem"}
- storage.operations{netapp.storage.type="aggregate",storage.io.direction="read",storage.type="pool"}
- storage.operations{netapp.storage.type="aggregate",storage.io.direction="write",storage.type="pool"}
- storage.operations{netapp.storage.type="cluster",storage.io.direction="read",storage.type="storage_system"}
- storage.operations{netapp.storage.type="cluster",storage.io.direction="write",storage.type="storage_system"}
- storage.operations{netapp.storage.type="lun",storage.io.direction="read",storage.type="volume"}
- storage.operations{netapp.storage.type="lun",storage.io.direction="write",storage.type="volume"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="cifs",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="fcp",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="iscsi",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="nfs_v3",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="nfs_v4",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="read",storage.protocol="nfs_v41",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="cifs",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="fcp",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="iscsi",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="nfs_v3",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="nfs_v4",storage.type="filer"}
- storage.operations{netapp.storage.type="svm",storage.io.direction="write",storage.protocol="nfs_v41",storage.type="filer"}
- storage.operations{netapp.storage.type="volume",storage.io.direction="read",storage.type="filesystem"}
- storage.operations{netapp.storage.type="volume",storage.io.direction="write",storage.type="filesystem"}
- storage.provisioning{netapp.storage.type="aggregate",storage.provisioning.state="configured",storage.type="pool"}
- storage.provisioning{netapp.storage.type="aggregate",storage.provisioning.state="subscribed",storage.type="pool"}
- storage.provisioning{netapp.storage.type="cluster",storage.provisioning.state="committed",storage.type="storage_system"}
- storage.provisioning{netapp.storage.type="cluster",storage.provisioning.state="configured",storage.type="storage_system"}
- storage.provisioning{netapp.storage.type="cluster",storage.provisioning.state="subscribed",storage.type="storage_system"}
- storage.size{netapp.storage.type="cluster",storage.type="storage_system"}
- storage.status{netapp.storage.type="aggregate",storage.type="pool"}
- storage.status{netapp.storage.type="lun",storage.type="volume"}
- storage.status{netapp.storage.type="svm",storage.type="filer"}
- storage.status{netapp.storage.type="volume",storage.type="filesystem"}
- storage.usage{netapp.storage.type="aggregate",storage.provisioning.state="free",storage.type="pool"}
- storage.usage{netapp.storage.type="aggregate",storage.provisioning.state="used",storage.type="pool"}
- storage.usage{netapp.storage.type="cluster",storage.provisioning.state="free",storage.type="storage_system"}
- storage.usage{netapp.storage.type="cluster",storage.provisioning.state="free_for_pools",storage.type="storage_system"}
- storage.usage{netapp.storage.type="cluster",storage.provisioning.state="free_in_pools",storage.type="storage_system"}
- storage.usage{netapp.storage.type="cluster",storage.provisioning.state="used",storage.type="storage_system"}
- storage.usage{netapp.storage.type="lun",storage.provisioning.state="free",storage.type="volume"}
- storage.usage{netapp.storage.type="lun",storage.provisioning.state="used",storage.type="volume"}
- storage.usage{netapp.storage.type="volume",storage.provisioning.state="used",storage.type="filesystem"}

## http

### Standard OpenTelemetry

- http.client.errors
- http.client.errors{error.type="busy"}
- http.client.errors{error.type="incomplete"}
- http.client.io
- http.client.io{network.io.direction="receive"}
- http.client.io{network.io.direction="receive",protocol.version="http1"}
- http.client.io{network.io.direction="transmit"}
- http.client.io{network.io.direction="transmit",protocol.version="http1"}
- http.client.requests
- http.client.requests{network.io.direction="receive",protocol.version="http3"}
- http.client.requests{network.io.direction="transmit",protocol.version="http3"}
- http.server.errors
- http.server.errors{error.type="incomplete"}
- http.server.grpc.errors
- http.server.grpc.errors{protocol.version="http2"}
- http.server.grpc.requests
- http.server.grpc.requests{network.io.direction="receive",protocol.version="http2"}
- http.server.grpc.requests{network.io.direction="transmit",protocol.version="http2"}
- http.server.io
- http.server.io{network.io.direction="receive"}
- http.server.io{network.io.direction="receive",protocol.version="http1"}
- http.server.io{network.io.direction="transmit"}
- http.server.io{network.io.direction="transmit",protocol.version="http1"}
- http.server.requests
- http.server.requests{http.method.type="get",protocol.version="http1"}
- http.server.requests{http.method.type="get"}
- http.server.requests{http.method.type="other",protocol.version="http1"}
- http.server.requests{http.method.type="other"}
- http.server.requests{http.method.type="post",protocol.version="http1"}
- http.server.requests{http.method.type="post"}
- http.server.requests{network.io.direction="receive",protocol.version="http1"}
- http.server.requests{network.io.direction="receive",protocol.version="http2"}
- http.server.requests{network.io.direction="receive",protocol.version="http3"}
- http.server.requests{network.io.direction="transmit",protocol.version="http1"}
- http.server.requests{network.io.direction="transmit",protocol.version="http2"}
- http.server.requests{network.io.direction="transmit",protocol.version="http3"}

### Vendor-Specific

_None_

## firewall

### Standard OpenTelemetry

- firewall.connections
- firewall.connections{state="aborted"}
- firewall.connections{state="attempted"}
- firewall.connections{state="highest"}
- firewall.current_connections
- firewall.network.connections
- firewall.network.connections{protocol="other_ip"}
- firewall.network.connections{protocol="tcp"}
- firewall.network.connections{protocol="udp"}
- firewall.sessions
- firewall.sessions.limit
- firewall.sessions.limit{protocol="ssl"}
- firewall.sessions.utilization
- firewall.sessions{protocol="icmp"}
- firewall.sessions{protocol="ssl"}
- firewall.sessions{protocol="tcp"}
- firewall.sessions{protocol="udp"}
- firewall.ssl.io
- firewall.ssl.io{direction="receive",operation.type="decrypt"}
- firewall.ssl.io{direction="receive",operation.type="encrypt"}
- firewall.ssl.io{direction="transmit",operation.type="decrypt"}
- firewall.ssl.io{direction="transmit",operation.type="encrypt"}
- firewall.vpn.dropped
- firewall.vpn.dropped{direction="receive",tunnel.phase="phase_1"}
- firewall.vpn.dropped{direction="receive",tunnel.phase="phase_2"}
- firewall.vpn.dropped{direction="transmit",tunnel.phase="phase_1"}
- firewall.vpn.dropped{direction="transmit",tunnel.phase="phase_2"}
- firewall.vpn.io
- firewall.vpn.io{direction="receive",tunnel.phase="phase_1"}
- firewall.vpn.io{direction="receive",tunnel.phase="phase_2"}
- firewall.vpn.io{direction="transmit",tunnel.phase="phase_1"}
- firewall.vpn.io{direction="transmit",tunnel.phase="phase_2"}
- firewall.vpn.packets
- firewall.vpn.packets{direction="receive",tunnel.phase="phase_1"}
- firewall.vpn.packets{direction="receive",tunnel.phase="phase_2"}
- firewall.vpn.packets{direction="transmit",tunnel.phase="phase_1"}
- firewall.vpn.packets{direction="transmit",tunnel.phase="phase_2"}
- firewall.vpn.tunnels
- firewall.vpn.tunnels{tunnel.phase="phase_1"}
- firewall.vpn.tunnels{tunnel.phase="phase_2"}
- firewall.zone.connections
- firewall.zone.connections{protocol="other_ip"}
- firewall.zone.connections{protocol="tcp"}
- firewall.zone.connections{protocol="udp"}

### Vendor-Specific

- firewall.palo_alto.gpg.tunnels.limit
- firewall.palo_alto.gpg.tunnels.usage
- firewall.palo_alto.gpg.utilization
- firewall.palo_alto.panorama.status
- firewall.palo_alto.vsys.connections
- firewall.palo_alto.vsys.connections{protocol="other"}
- firewall.palo_alto.vsys.connections{protocol="tcp"}
- firewall.palo_alto.vsys.connections{protocol="udp"}
- firewall.palo_alto.vsys.sessions
- firewall.palo_alto.vsys.sessions.limit
- firewall.palo_alto.vsys.sessions.utilization

## ssl

### Standard OpenTelemetry

- ssl.active_sessions
- ssl.cards
- ssl.cards{card.type="crypto_card"}
- ssl.cards{card.type="secondary_crypto_card"}
- ssl.cards{card.type="secondary_ssl_card"}
- ssl.cards{card.type="ssl_card"}
- ssl.encryptions
- ssl.encryptions{encryption.type="decrypt"}
- ssl.encryptions{encryption.type="encrypt"}
- ssl.engine.up
- ssl.hashes
- ssl.hashes{hash.layer="back-end",hash.protocol="md5"}
- ssl.hashes{hash.layer="back-end",hash.protocol="sha"}
- ssl.hashes{hash.layer="back-end",hash.protocol="sha256"}
- ssl.hashes{hash.layer="back-end",hash.protocol="sha384"}
- ssl.hashes{hash.layer="front-end",hash.protocol="md5"}
- ssl.hashes{hash.layer="front-end",hash.protocol="sha"}
- ssl.hashes{hash.layer="front-end",hash.protocol="sha256"}
- ssl.hashes{hash.layer="front-end",hash.protocol="sha384"}
- ssl.queue_size
- ssl.sessions
- ssl.sessions{ssl.version="dtls_v1"}
- ssl.sessions{ssl.version="dtls_v1.2"}
- ssl.sessions{ssl.version="ssl_v2"}
- ssl.sessions{ssl.version="ssl_v3"}
- ssl.sessions{ssl.version="tls_v1"}
- ssl.sessions{ssl.version="tls_v1.1"}
- ssl.sessions{ssl.version="tls_v1.2"}
- ssl.sessions{ssl.version="tls_v1.3"}
- ssl.transactions
- ssl.transactions{ssl.version="dtls_v1"}
- ssl.transactions{ssl.version="dtls_v1.2"}
- ssl.transactions{ssl.version="ssl_v2"}
- ssl.transactions{ssl.version="ssl_v3"}
- ssl.transactions{ssl.version="tls_v1"}
- ssl.transactions{ssl.version="tls_v1.1"}
- ssl.transactions{ssl.version="tls_v1.2"}
- ssl.transactions{ssl.version="tls_v1.3"}

### Vendor-Specific

_None_

## tcp

### Standard OpenTelemetry

- tcp.client.errors{error.type="out_of_order",network.io.direction="receive"}
- tcp.client.packets{network.io.direction="receive",tcp.method="FIN"}
- tcp.server.errors{error.type="out_of_order",network.io.direction="receive"}
- tcp.server.io{network.io.direction="receive"}
- tcp.server.io{network.io.direction="transmit"}
- tcp.server.packets{network.io.direction="receive",tcp.method="FIN"}
- tcp.server.packets{network.io.direction="receive",tcp.method="SYN"}
- tcp.server.packets{network.io.direction="receive",tcp.method="all"}
- tcp.server.packets{network.io.direction="transmit",tcp.method="all"}

### Vendor-Specific

_None_

## udp

### Standard OpenTelemetry

- udp.server.errors{error.type="limit_exceeded"}
- udp.server.io{network.io.direction="receive"}
- udp.server.io{network.io.direction="transmit"}
- udp.server.limit
- udp.server.packets{network.io.direction="receive"}
- udp.server.packets{network.io.direction="transmit"}

### Vendor-Specific

_None_

## lb_server

### Standard OpenTelemetry

- lb_server.connections{connection.type="backend"}
- lb_server.connections{connection.type="client"}
- lb_server.hits
- lb_server.io{network.io.direction="receive"}
- lb_server.io{network.io.direction="transmit"}
- lb_server.packets{network.io.direction="receive"}
- lb_server.packets{network.io.direction="transmit"}
- lb_server.queue_size{queue.type="surge"}
- lb_server.requests{network.io.direction="receive"}
- lb_server.requests{network.io.direction="transmit"}
- lb_server.vserver.spillovers

### Vendor-Specific

_None_

## service

### Standard OpenTelemetry

- service.connections{state="established"}
- service.current_transactions
- service.hits
- service.limit
- service.queue_size{queue.type="reuse"}
- service.queue_size{queue.type="surge"}
- service.response_time
- service.transactions.io{transaction.type="request"}
- service.transactions.io{transaction.type="response"}
- service.transactions{transaction.type="request"}
- service.transactions{transaction.type="response"}
- service.utilization

### Vendor-Specific

_None_

## policy

### Standard OpenTelemetry

- policy.hits
- policy.undefhits

### Vendor-Specific

_None_

## gen_ai (Generative AI)

### Standard OpenTelemetry

The `gen_ai.server.*` metrics listed here are vendor-neutral extensions defined by MetricsHub, except `gen_ai.server.request.queued`, `gen_ai.server.request.running` and `gen_ai.server.kv_cache.utilization`, which have the names of the [model server contract](https://github.com/kubernetes-sigs/model-serving-signals/blob/main/site-src/reference/contract.md) of the Kubernetes model-serving-signals project. They use the OpenTelemetry `gen_ai` namespace.

- gen_ai.server.errors{error.type="admission_rejected"}
- gen_ai.server.errors{error.type="corrupted"}
- gen_ai.server.first_outputs
- gen_ai.server.first_token_time
- gen_ai.server.gpu.count
- gen_ai.server.inter_token_time
- gen_ai.server.kv_cache.limit
- gen_ai.server.kv_cache.utilization
- gen_ai.server.operation_time{gen_ai.operation.phase="decode"}
- gen_ai.server.operation_time{gen_ai.operation.phase="prefill"}
- gen_ai.server.operation_time{gen_ai.operation.phase="queue"}
- gen_ai.server.operations{gen_ai.response.finish_reason="abort"}
- gen_ai.server.operations{gen_ai.response.finish_reason="error"}
- gen_ai.server.operations{gen_ai.response.finish_reason="length"}
- gen_ai.server.operations{gen_ai.response.finish_reason="other"}
- gen_ai.server.operations{gen_ai.response.finish_reason="repetition"}
- gen_ai.server.operations{gen_ai.response.finish_reason="stop"}
- gen_ai.server.preemptions
- gen_ai.server.prefix_cache.queries{gen_ai.cache.state="hit"}
- gen_ai.server.prefix_cache.queries{gen_ai.cache.state="miss"}
- gen_ai.server.request.queued
- gen_ai.server.request.running
- gen_ai.server.request_time
- gen_ai.server.token_intervals
- gen_ai.server.tokens{gen_ai.cache.state="hit",gen_ai.token.type="input"}
- gen_ai.server.tokens{gen_ai.cache.state="miss",gen_ai.token.type="input"}
- gen_ai.server.tokens{gen_ai.token.type="output"}

### Vendor-Specific

_None_
