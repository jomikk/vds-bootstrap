
set search_path = postgres,public;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[1]]'); commit;

begin transaction isolation level read uncommitted;

insert into dat2(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[2]]'); commit;

begin transaction isolation level read committed;

insert into dat2(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[3]]'); commit;

begin transaction isolation level repeatable read ;

insert into dat2(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Exit'); commit;



/*
thread 10

2025-08-19 16:01:58.080 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B00000095"
2025-08-19 16:01:58.082 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B00000096"
2025-08-19 16:01:58.082 MSK [188723] DEBUG:  SlruScanDirectory invoking callback on pg_subtrans/000000000000000
2025-08-19 16:01:58.082 MSK [188723] LOG:  checkpoint complete: wrote 0 buffers (0.0%); 0 WAL file(s) added, 0 removed, 33 recycled; write=16.836 s, sync=0.109 s, total=17.010 s; sync files=2, longest=0.107 s, average=0.055 s; distance=540709 kB, estimate=541080 kB; lsn=1B/AAF9B4C0, redo lsn=1B/9701C810
2025-08-19 16:01:59.329 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BAE..1BAF
2025-08-19 16:02:01.062 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BB0..1BB1
2025-08-19 16:02:02.770 MSK [188724] DEBUG:  snapshot of 0+0 running transaction ids (lsn 1B/B07C4958 oldest xid 986 latest complete 985 next xid 986)
2025-08-19 16:02:02.770 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BB2..1BB3
2025-08-19 16:02:04.402 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BB4..1BB5
2025-08-19 16:02:05.869 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BB6..1BB7
2025-08-19 16:02:07.551 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BB8..1BB9
2025-08-19 16:02:08.739 MSK [188723] LOG:  checkpoints are occurring too frequently (27 seconds apart)
2025-08-19 16:02:08.739 MSK [188723] HINT:  Consider increasing the configuration parameter "max_wal_size".
2025-08-19 16:02:08.739 MSK [188723] LOG:  checkpoint starting: wal
2025-08-19 16:02:08.739 MSK [188723] DEBUG:  performing replication slot checkpoint
2025-08-19 16:02:09.132 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BBA..1BBA
2025-08-19 16:02:10.754 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BBB..1BBD
2025-08-19 16:02:12.476 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BBE..1BBF
2025-08-19 16:02:14.100 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BC0..1BC1
2025-08-19 16:02:15.745 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BC2..1BC3
2025-08-19 16:02:17.460 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BC4..1BC5
2025-08-19 16:02:17.860 MSK [188724] DEBUG:  snapshot of 0+0 running transaction ids (lsn 1B/C2FFD4B8 oldest xid 986 latest complete 985 next xid 986)
2025-08-19 16:02:19.072 MSK [188722] DEBUG:  postmaster received pmsignal signal
2025-08-19 16:02:19.078 MSK [190543] DEBUG:  autovacuum: processing database "postgres"
2025-08-19 16:02:19.080 MSK [188722] DEBUG:  server process (PID 190543) exited with exit code 0
2025-08-19 16:02:19.171 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BC6..1BC7
2025-08-19 16:02:20.855 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BC8..1BC9
2025-08-19 16:02:22.520 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BCA..1BCA
2025-08-19 16:02:24.226 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BCB..1BCD
2025-08-19 16:02:25.590 MSK [188723] DEBUG:  checkpoint sync: number=1 file=base/5/16439_vm time=2.854 ms
2025-08-19 16:02:25.696 MSK [188723] DEBUG:  checkpoint sync: number=2 file=base/5/16439.9 time=105.145 ms
2025-08-19 16:02:25.707 MSK [188723] DEBUG:  checkpoint sync: number=3 file=base/5/16439.10 time=11.620 ms
2025-08-19 16:02:25.707 MSK [188723] DEBUG:  snapshot of 0+0 running transaction ids (lsn 1B/CC4859A0 oldest xid 986 latest complete 985 next xid 986)
2025-08-19 16:02:25.710 MSK [188723] DEBUG:  attempting to remove WAL segments older than log file 000000000000001B000000B7
2025-08-19 16:02:25.711 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B00000097"
2025-08-19 16:02:25.713 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B00000098"
2025-08-19 16:02:25.714 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B00000099"
2025-08-19 16:02:25.716 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B0000009A"
2025-08-19 16:02:25.718 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B0000009B"
2025-08-19 16:02:25.720 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B0000009C"
2025-08-19 16:02:25.721 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B0000009D"
2025-08-19 16:02:25.723 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B0000009E"
2025-08-19 16:02:25.725 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B0000009F"
2025-08-19 16:02:25.727 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A0"
2025-08-19 16:02:25.729 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A1"
2025-08-19 16:02:25.730 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A2"
2025-08-19 16:02:25.732 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A3"
2025-08-19 16:02:25.734 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A4"
2025-08-19 16:02:25.737 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A5"
2025-08-19 16:02:25.739 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A6"
2025-08-19 16:02:25.741 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A7"
2025-08-19 16:02:25.743 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A8"
2025-08-19 16:02:25.745 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000A9"
2025-08-19 16:02:25.746 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000AA"
2025-08-19 16:02:25.748 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000AB"
2025-08-19 16:02:25.750 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000AC"
2025-08-19 16:02:25.752 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000AD"
2025-08-19 16:02:25.754 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000AE"
2025-08-19 16:02:25.756 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000AF"
2025-08-19 16:02:25.757 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B0"
2025-08-19 16:02:25.759 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B1"
2025-08-19 16:02:25.761 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B2"
2025-08-19 16:02:25.763 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B3"
2025-08-19 16:02:25.765 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B4"
2025-08-19 16:02:25.767 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B5"
2025-08-19 16:02:25.769 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B6"
2025-08-19 16:02:25.771 MSK [188723] DEBUG:  recycled write-ahead log file "000000010000001B000000B7"
2025-08-19 16:02:25.771 MSK [188723] DEBUG:  SlruScanDirectory invoking callback on pg_subtrans/000000000000000
2025-08-19 16:02:25.771 MSK [188723] LOG:  checkpoint complete: wrote 1 buffers (0.0%); 0 WAL file(s) added, 0 removed, 33 recycled; write=16.845 s, sync=0.120 s, total=17.033 s; sync files=3, longest=0.106 s, average=0.040 s; distance=540620 kB, estimate=541034 kB; lsn=1B/CC4859A0, redo lsn=1B/B800FB20
2025-08-19 16:02:25.936 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BCE..1BCF
2025-08-19 16:02:27.645 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BD0..1BD1
2025-08-19 16:02:29.367 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BD2..1BD3
2025-08-19 16:02:31.060 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BD4..1BD5
2025-08-19 16:02:32.738 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BD6..1BD7
2025-08-19 16:02:32.939 MSK [188724] DEBUG:  snapshot of 0+0 running transaction ids (lsn 1B/D4CC87E0 oldest xid 986 latest complete 985 next xid 986)
2025-08-19 16:02:34.428 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BD8..1BD9
2025-08-19 16:02:36.137 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BDA..1BDB
2025-08-19 16:02:36.504 MSK [188723] LOG:  checkpoints are occurring too frequently (28 seconds apart)
2025-08-19 16:02:36.504 MSK [188723] HINT:  Consider increasing the configuration parameter "max_wal_size".
2025-08-19 16:02:36.504 MSK [188723] LOG:  checkpoint starting: wal
2025-08-19 16:02:36.504 MSK [188723] DEBUG:  performing replication slot checkpoint
2025-08-19 16:02:37.843 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BDC..1BDD
2025-08-19 16:02:39.516 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BDE..1BDF
2025-08-19 16:02:41.235 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BE0..1BE1
2025-08-19 16:02:42.962 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BE2..1BE3
2025-08-19 16:02:44.677 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BE4..1BE5
2025-08-19 16:02:46.359 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BE6..1BE7
2025-08-19 16:02:48.078 MSK [188724] DEBUG:  snapshot of 0+0 running transaction ids (lsn 1B/E69A1C30 oldest xid 986 latest complete 985 next xid 986)
2025-08-19 16:02:48.078 MSK [188724] DEBUG:  xlog-bgwriter: about to create WAL segments 1BE8..1BE9




*/
