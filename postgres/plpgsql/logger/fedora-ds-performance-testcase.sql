select version();


select pg_current_logfile();


execute col('pDepoAccrualObject');
execute idx('pDepoAccrualObject');

show seq_page_cost;



delete from pRecalculatePlanAmount where spid = pg_backend_pid();

select count(1) from townerpayment;


insert
  into pRecalculatePlanAmount
       (
        SPID,
        OwnerPaymentID
       )
select pg_backend_pid(),
       OwnerPaymentID
  from townerpayment;

set max_parallel_workers_per_gather to 0;

-- duration: 3854951.543 ms planning: 0.000 ms plan:
-- Query Text:
 UPDATE
        /*+ IndexScan(p precalculateplanamount_xpkprecalculateplanamount)
	        IndexScan(op townerpayment_xpktownerpayment) */
	    /*! ForceOrder() */
	    pRecalculatePlanAmount p
    SET RecPmntAmountPlan = coalesce((SELECT /*+ IndexScan(cpa tcalcplanamount_xie1tcalcplanamount) */
                                             sum(cpa.RecPmntAmount + cpa.WHoldRecPmntAmountTax)
	                                    FROM tCalcPlanAmount cpa
	                                   WHERE cpa.OwnerPaymentID = op.OwnerPaymentID
	                                     AND NOT EXISTS(SELECT /*+ IndexScan(cr tcstrelation_xpktcstrelation)
	                                                                   IndexScan(opq townerpaymentqty_xpktownerpaymentqty) */
	                                                           1
	                                                      FROM tCSTRelation cr
	                                                     INNER JOIN tOwnerPaymentQty opq
	                                                             ON opq.OwnerPaymentQtyID = cr.Object2ID
	                                                            AND opq.Type = 1
	                                                     WHERE cr.RelType = 70 AND cr.Object1ID = cpa.CalcPlanAmountID)), 0)
   FROM tOwnerPayment op
  WHERE (p.SPID = pg_backend_pid())
    AND (op.OwnerPaymentID = p.OwnerPaymentID);





	Update on precalculateplanamount p  (cost=0.80..70.99 rows=0 width=0)
	  ->  Nested Loop  (cost=0.80..70.99 rows=1 width=44)
	        ->  Index Scan using precalculateplanamount_xpkprecalculateplanamount on precalculateplanamount p  (cost=0.39..12.66 rows=10 width=38)
	              Index Cond: ((spid)::numeric = '1163524'::numeric)
	        ->  Index Scan using townerpayment_xpktownerpayment on townerpayment op  (cost=0.42..3.50 rows=1 width=14)
	              Index Cond: ((ownerpaymentid)::numeric = (p.ownerpaymentid)::numeric)
	        SubPlan 1
	          ->  Aggregate  (cost=12.29..13.29 rows=1 width=32)
	                ->  Nested Loop Anti Join  (cost=1.25..12.28 rows=1 width=8)
	                      Join Filter: ((cr.object1id)::numeric = (cpa.calcplanamountid)::numeric)
	                      ->  Index Scan using tcalcplanamount_xie1tcalcplanamount on tcalcplanamount cpa  (cost=0.42..3.63 rows=1 width=16)
	                            Index Cond: ((ownerpaymentid)::numeric = (op.ownerpaymentid)::numeric)
	                      ->  Nested Loop  (cost=0.83..7.65 rows=1 width=8)
	                            ->  Index Scan using tcstrelation_xpktcstrelation on tcstrelation cr  (cost=0.42..3.02 rows=1 width=16)
	                                  Index Cond: ((reltype)::integer = 70)
	                            ->  Index Scan using townerpaymentqty_xpktownerpaymentqty on townerpaymentqty opq  (cost=0.41..3.63 rows=1 width=8)
	                                  Index Cond: ((ownerpaymentqtyid)::numeric = (cr.object2id)::numeric)
	                                  Filter: ((type)::integer = 1)







--  duration: 1045443.095 ms planning: 0.000 ms plan:
-- 	Query Text:
UPDATE /*+ IndexScan(r1 pcalcplanamount_distribute_xpkpcalcplanamount_distribute) */
       pCalcPlanAmount_Distribute r1
   SET TotalReduceRecPmntAmountTax = (SELECT /*+ IndexScan(r2 pcalcplanamount_distribute_xie1pcalcplanamount_distribute) */
                                             sum(r2.ReduceRecPmntAmountTax)
                                        FROM pCalcPlanAmount_Distribute r2
                                       WHERE r2.SPID = r1.SPID
                                         AND r2.GetListCmltv_LinkID = r1.GetListCmltv_LinkID)
     , TotalReduceNatAmountTax     = (SELECT /*+ IndexScan(r3 pcalcplanamount_distribute_xie1pcalcplanamount_distribute) */
                                             sum(r3.ReduceNatAmountTax)
                                        FROM pCalcPlanAmount_Distribute r3
                                       WHERE r3.SPID = r1.SPID
                                         AND r3.GetListCmltv_LinkID = r1.GetListCmltv_LinkID)
WHERE r1.SPID = var__SPID_CONSTANT

	Update on pcalcplanamount_distribute r1  (cost=0.26..284.83 rows=0 width=0)
	  ->  Index Scan using pcalcplanamount_distribute_xpkpcalcplanamount_distribute on pcalcplanamount_distribute r1  (cost=0.26..284.83 rows=10 width=70)
	        Index Cond: ((spid)::numeric = '1163524'::numeric)
	        SubPlan 1
	          ->  Aggregate  (cost=12.61..13.61 rows=1 width=32)
	                ->  Index Scan using pcalcplanamount_distribute_xie1pcalcplanamount_distribute on pcalcplanamount_distribute r2  (cost=0.26..12.58 rows=10 width=32)
	                      Index Cond: ((spid)::numeric = (r1.spid)::numeric)
	                      Filter: ((getlistcmltv_linkid)::numeric = (r1.getlistcmltv_linkid)::numeric)
	        SubPlan 2
	          ->  Aggregate  (cost=12.61..13.61 rows=1 width=32)
	                ->  Index Scan using pcalcplanamount_distribute_xie1pcalcplanamount_distribute on pcalcplanamount_distribute r3  (cost=0.26..12.58 rows=10 width=32)
	                      Index Cond: ((spid)::numeric = (r1.spid)::numeric)
	                      Filter: ((getlistcmltv_linkid)::numeric = (r1.getlistcmltv_linkid)::numeric)


-- =====================================================================================================================

delete from pDepoAccrualObject where SPID = pg_backend_pid();


insert
  into pDepoAccrualObject
       (
        SPID,
        SecurityID,
        CorpActionIssuerID,
        NTFID
       )
select pg_backend_pid(),
       ceil(1000 * random()) + 1000,
ceil(10000 * random()) + 10000,
0
  from generate_series(1,2000) as t(value);


select * from pDepoAccrualObject where SPID = pg_backend_pid();

select count(1) from pDepoAccrualObject;


select  SecurityID, CorpActionIssuerID, OrderID from pDepoAccrualObject
         where SPID = pg_backend_pid()
order by SecurityID, CorpActionIssuerID;


--  duration: 1051459.400 ms planning: 0.000 ms plan:
-- 	Query Text:

EXPLAIN(analyze true, verbose true, buffers true, timing true)
UPDATE /*+ IndexScan(p pdepoaccrualobject_xpkpdepoaccrualobject) */
    pDepoAccrualObject p
SET OrderID = CASE
                  WHEN EXISTS(SELECT /*+ IndexScan(pp pdepoaccrualobject_xpkpdepoaccrualobject) */
                                  1
                              FROM pDepoAccrualObject pp
                              WHERE pp.SPID = p.SPID
                                AND pp.SecurityID = p.SecurityID
                                AND pp.CorpActionIssuerID <> p.CorpActionIssuerID) THEN p.CorpActionIssuerID
                  ELSE 1 END
WHERE p.SPID = pg_backend_pid() --var__SPID_CONSTANT
  AND p.NTFID = 0;


	Update on pdepoaccrualobject p  (cost=0.39..28.96 rows=0 width=0)
	  ->  Index Scan using pdepoaccrualobject_xpkpdepoaccrualobject on pdepoaccrualobject p  (cost=0.39..28.96 rows=10 width=38)
	        Index Cond: ((spid)::numeric = '1163524'::numeric)
	        Filter: ((ntfid)::numeric = '0'::numeric)
	        SubPlan 1
	          ->  Index Scan using pdepoaccrualobject_xpkpdepoaccrualobject on pdepoaccrualobject pp  (cost=0.39..12.76 rows=10 width=0)
	                Index Cond: ((spid)::numeric = (p.spid)::numeric)
	                Filter: (((corpactionissuerid)::numeric <> (p.corpactionissuerid)::numeric) AND ((securityid)::numeric = (p.securityid)::numeric))



 duration: 3854951.543 ms planning: 0.000 ms plan:
	Query Text: UPDATE /*+ IndexScan(p precalculateplanamount_xpkprecalculateplanamount)
	               IndexScan(op townerpayment_xpktownerpayment) */
	           /*! ForceOrder() */
	           pRecalculatePlanAmount p
	       SET RecPmntAmountPlan = coalesce((    SELECT /*+ IndexScan(cpa tcalcplanamount_xie1tcalcplanamount) */
	           sum(cpa.RecPmntAmount + cpa.WHoldRecPmntAmountTax)
	      FROM tCalcPlanAmount cpa
	     WHERE cpa.OwnerPaymentID = op.OwnerPaymentID AND NOT EXISTS(    SELECT /*+ IndexScan(cr tcstrelation_xpktcstrelation)
	               IndexScan(opq townerpaymentqty_xpktownerpaymentqty) */
	           1
	      FROM tCSTRelation cr
	    INNER JOIN tOwnerPaymentQty opq
	             ON opq.OwnerPaymentQtyID = cr.Object2ID AND opq.Type = 1
	     WHERE cr.RelType = 70 AND cr.Object1ID = cpa.CalcPlanAmountID)), 0)
	      FROM tOwnerPayment op
	     WHERE (p.SPID = var__SPID_CONSTANT) AND (op.OwnerPaymentID = p.OwnerPaymentID)
	Update on precalculateplanamount p  (cost=0.80..70.99 rows=0 width=0)
	  ->  Nested Loop  (cost=0.80..70.99 rows=1 width=44)
	        ->  Index Scan using precalculateplanamount_xpkprecalculateplanamount on precalculateplanamount p  (cost=0.39..12.66 rows=10 width=38)
	              Index Cond: ((spid)::numeric = '1163524'::numeric)
	        ->  Index Scan using townerpayment_xpktownerpayment on townerpayment op  (cost=0.42..3.50 rows=1 width=14)
	              Index Cond: ((ownerpaymentid)::numeric = (p.ownerpaymentid)::numeric)
	        SubPlan 1
	          ->  Aggregate  (cost=12.29..13.29 rows=1 width=32)
	                ->  Nested Loop Anti Join  (cost=1.25..12.28 rows=1 width=8)
	                      Join Filter: ((cr.object1id)::numeric = (cpa.calcplanamountid)::numeric)
	                      ->  Index Scan using tcalcplanamount_xie1tcalcplanamount on tcalcplanamount cpa  (cost=0.42..3.63 rows=1 width=16)
	                            Index Cond: ((ownerpaymentid)::numeric = (op.ownerpaymentid)::numeric)
	                      ->  Nested Loop  (cost=0.83..7.65 rows=1 width=8)
	                            ->  Index Scan using tcstrelation_xpktcstrelation on tcstrelation cr  (cost=0.42..3.02 rows=1 width=16)
	                                  Index Cond: ((reltype)::integer = 70)
	                            ->  Index Scan using townerpaymentqty_xpktownerpaymentqty on townerpaymentqty opq  (cost=0.41..3.63 rows=1 width=8)
	                                  Index Cond: ((ownerpaymentqtyid)::numeric = (cr.object2id)::numeric)
	                                  Filter: ((type)::integer = 1)



select count(*) from tcorpactionissuer




Sort  (cost=4868406.41..4899057.93 rows=12260608 width=52) (actual time=2056.462..2056.480 rows=756 loops=1)
"  Output: l.item, l.tp, l.pid, (round(((regexp_substr(r.line, (dr.pattern)::text, 1, 1, 'i'::text, 1))::numeric / 1000.0), 2))"
  Sort Key: l.item
  Sort Method: quicksort  Memory: 60kB
  Buffers: shared hit=17669 read=11697 dirtied=1
  ->  Nested Loop  (cost=3955.21..2167674.91 rows=12260608 width=52) (actual time=24.579..2056.144 rows=756 loops=1)
"        Output: l.item, l.tp, l.pid, round(((regexp_substr(r.line, (dr.pattern)::text, 1, 1, 'i'::text, 1))::numeric / 1000.0), 2)"
        Join Filter: ((r.item >= l.item) AND (r.item <= l.next))
        Rows Removed by Join Filter: 1868661
        Buffers: shared hit=17669 read=11697 dirtied=1
        ->  Nested Loop  (cost=0.29..75582.16 rows=10020 width=587) (actual time=8.220..1888.728 rows=2463 loops=1)
"              Output: r.line, r.item, dr.pattern"
"              Join Filter: (regexp_count(r.line, (dr.pattern)::text, 1) = 1)"
              Rows Removed by Join Filter: 2001450
              Buffers: shared hit=13775 read=11697 dirtied=1
              ->  Nested Loop  (cost=0.29..16.34 rows=1 width=516) (actual time=0.042..0.049 rows=1 loops=1)
                    Output: dr.pattern
                    Buffers: shared hit=2 read=2 dirtied=1
                    ->  Index Only Scan using log_regex_pkey on public.log_regex st  (cost=0.14..8.16 rows=1 width=0) (actual time=0.038..0.039 rows=1 loops=1)
                          Output: st.brief
                          Index Cond: (st.brief = 'statement'::text)
                          Heap Fetches: 1
                          Buffers: shared read=2 dirtied=1
                    ->  Index Scan using log_regex_pkey on public.log_regex dr  (cost=0.14..8.16 rows=1 width=516) (actual time=0.002..0.006 rows=1 loops=1)
"                          Output: dr.brief, dr.pattern"
                          Index Cond: ((dr.brief)::text = 'duration'::text)
                          Buffers: shared hit=2
              ->  Seq Scan on public.log_raw r  (cost=0.00..45507.13 rows=2003913 width=71) (actual time=0.005..93.562 rows=2003913 loops=1)
"                    Output: r.item, r.line"
                    Buffers: shared hit=13773 read=11695
        ->  Materialize  (cost=3954.92..7733.13 rows=11013 width=24) (actual time=0.007..0.029 rows=759 loops=2463)
"              Output: l.item, l.tp, l.pid, l.next"
              Buffers: shared hit=3894
              ->  Hash Join  (cost=3954.92..7678.07 rows=11013 width=24) (actual time=16.258..25.001 rows=759 loops=1)
"                    Output: l.item, l.tp, l.pid, l.next"
                    Inner Unique: true
                    Hash Cond: (l.next = c.item)
                    Buffers: shared hit=3894
                    ->  Seq Scan on public.log_data l  (cost=0.00..3592.07 rows=49931 width=24) (actual time=0.482..7.120 rows=24861 loops=1)
"                          Output: l.item, l.next, l.head, l.tp, l.tz, l.pid, l.usr, l.db, l.app, l.client, l.label, l.duration, l.stack, l.message"
                          Filter: (l.label = 'LOG'::text)
                          Rows Removed by Filter: 40976
                          Buffers: shared hit=1947
                    ->  Hash  (cost=3592.07..3592.07 rows=29028 width=4) (actual time=14.205..14.206 rows=14721 loops=1)
                          Output: c.item
                          Buckets: 32768  Batches: 1  Memory Usage: 774kB
                          Buffers: shared hit=1947
                          ->  Seq Scan on public.log_data c  (cost=0.00..3592.07 rows=29028 width=4) (actual time=4.661..12.242 rows=14721 loops=1)
                                Output: c.item
                                Filter: (c.label = 'CONTEXT'::text)
                                Rows Removed by Filter: 51116
                                Buffers: shared hit=1947
Planning:
  Buffers: shared hit=42 read=2
Planning Time: 0.526 ms
Execution Time: 2056.569 ms



Sort  (cost=216421561.88..216436930.78 rows=6147560 width=52) (actual time=111860.578..111860.599 rows=756 loops=1)
"  Output: l.item, l.tp, l.pid, (round(((regexp_substr(r.line, (dr.pattern)::text, CASE WHEN (r.item = l.item) THEN l.head ELSE 1 END, 1, 'i'::text, 1))::numeric / 1000.0), 2))"
  Sort Key: l.item
  Sort Method: quicksort  Memory: 60kB
  Buffers: shared hit=17703 read=11663
  ->  Nested Loop  (cost=2953.44..215308130.85 rows=6147560 width=52) (actual time=304.201..111859.310 rows=756 loops=1)
"        Output: l.item, l.tp, l.pid, round(((regexp_substr(r.line, (dr.pattern)::text, CASE WHEN (r.item = l.item) THEN l.head ELSE 1 END, 1, 'i'::text, 1))::numeric / 1000.0), 2)"
"        Join Filter: (regexp_count(r.line, (dr.pattern)::text, CASE WHEN (r.item = l.item) THEN l.head ELSE 1 END) = 1)"
        Rows Removed by Join Filter: 32108
        Buffers: shared hit=17703 read=11663
        ->  Nested Loop  (cost=0.29..16.34 rows=1 width=516) (actual time=0.009..0.014 rows=1 loops=1)
              Output: dr.pattern
              Buffers: shared hit=4
              ->  Index Only Scan using log_regex_pkey on public.log_regex st  (cost=0.14..8.16 rows=1 width=0) (actual time=0.006..0.008 rows=1 loops=1)
                    Output: st.brief
                    Index Cond: (st.brief = 'statement'::text)
                    Heap Fetches: 1
                    Buffers: shared hit=2
              ->  Index Scan using log_regex_pkey on public.log_regex dr  (cost=0.14..8.16 rows=1 width=516) (actual time=0.002..0.005 rows=1 loops=1)
"                    Output: dr.brief, dr.pattern"
                    Index Cond: ((dr.brief)::text = 'duration'::text)
                    Buffers: shared hit=2
        ->  Nested Loop  (cost=2953.15..193699441.92 rows=1229511954 width=95) (actual time=110.534..111784.937 rows=32864 loops=1)
"              Output: l.item, l.tp, l.pid, l.head, r.line, r.item"
              Join Filter: ((r.item >= l.item) AND (r.item <= l.next))
              Rows Removed by Join Filter: 1520937103
              Buffers: shared hit=17699 read=11663
              ->  Seq Scan on public.log_raw r  (cost=0.00..45507.13 rows=2003913 width=71) (actual time=0.004..298.851 rows=2003913 loops=1)
"                    Output: r.item, r.line"
                    Buffers: shared hit=13805 read=11663
              ->  Materialize  (cost=2953.15..5815.84 rows=5522 width=28) (actual time=0.000..0.018 rows=759 loops=2003913)
"                    Output: l.item, l.tp, l.pid, l.head, l.next"
                    Buffers: shared hit=3894
                    ->  Hash Join  (cost=2953.15..5788.23 rows=5522 width=28) (actual time=8.112..17.084 rows=759 loops=1)
"                          Output: l.item, l.tp, l.pid, l.head, l.next"
                          Inner Unique: true
                          Hash Cond: (l.next = c.item)
                          Buffers: shared hit=3894
                          ->  Seq Scan on public.log_data l  (cost=0.00..2769.96 rows=24807 width=28) (actual time=0.034..6.408 rows=24861 loops=1)
"                                Output: l.item, l.next, l.head, l.tp, l.tz, l.pid, l.usr, l.db, l.app, l.client, l.label, l.duration, l.stack, l.message"
                                Filter: (l.label = 'LOG'::text)
                                Rows Removed by Filter: 40976
                                Buffers: shared hit=1947
                          ->  Hash  (cost=2769.96..2769.96 rows=14655 width=4) (actual time=6.993..6.994 rows=14721 loops=1)
                                Output: c.item
                                Buckets: 16384  Batches: 1  Memory Usage: 646kB
                                Buffers: shared hit=1947
                                ->  Seq Scan on public.log_data c  (cost=0.00..2769.96 rows=14655 width=4) (actual time=0.596..5.598 rows=14721 loops=1)
                                      Output: c.item
                                      Filter: (c.label = 'CONTEXT'::text)
                                      Rows Removed by Filter: 51116
                                      Buffers: shared hit=1947
Planning:
  Buffers: shared hit=45 dirtied=4
Planning Time: 0.379 ms
Execution Time: 111860.646 ms


-- =====================================================================================================================

execute col('pAPI_SM_CurrentState');
execute idx('pCST_DepoOper_Template');
execute idx('pAPI_ACM_ObjectNTF');
execute idx('pobjectlink');


execute idx('pTRE_Oper_Subconto');
execute idx('pAPI_DocDepo_LinkID');







select current_setting('log_line_prefix');


-- =====================================================================================================================
delete from pTRE_Oper_Subconto where SPID = pg_backend_pid() ;
delete from pAPI_DocDepo_LinkID where SPID = pg_backend_pid() ;
delete from pAPI_Oper_MassCrtSubconto where SPID = pg_backend_pid() ;

insert into pTRE_Oper_Subconto (spid, linkid, chartype, subcontoid, subcontotype, accountid)

select pg_backend_pid() , 10*value, 1, rank() over (),0,value
  --from generate_series(1,20000) as t(value)      ;
  from generate_series(1,2000) as t(value)      ;


insert into pAPI_DocDepo_LinkID (spid, linkid, docdepoid)
select pg_backend_pid() , value, value
 --from generate_series(1,2000) as t(value)      ;  -- Insert on public.papi_oper_masscrtsubconto  (cost=8.03..9.04 rows=0 width=0) (actual time=137358.910..137358.922 rows=0 loops=1)
 from generate_series(1,20000) as t(value)      ;   -- Insert on public.papi_oper_masscrtsubconto  (cost=8.03..9.04 rows=0 width=0) (actual time=87715.685..87715.697 rows=0 loops=1)


EXPLAIN(analyze true, verbose true, buffers true, timing true)
INSERT INTO pAPI_Oper_MassCrtSubconto
	        (
	            SPID,
	            LinkID,
	            SubcontoSign,
	            SubcontoID
	        )
	        SELECT /*+ IndexScan(p ptre_oper_subconto_xpkptre_oper_subconto)
	                   IndexScan(l papi_docdepo_linkid_xpkpapi_docdepo_linkid) */
	               DISTINCT p.SPID,
	               l.LinkID,
	               p.CharType,
	               p.SubcontoID
	          FROM pTRE_Oper_Subconto p
	        INNER JOIN pAPI_DocDepo_LinkID l
	                 ON l.spid = p.spid AND l.DocDepoID = p.LinkID
	         WHERE p.SPID = pg_backend_pid() --var__SPID_CONSTANT




-- =====================================================================================================================
--  duration: 1412.498 ms planning: 0.000 ms plan:
--	Query Text:
delete from pCST_DepoInstrAccrual_Info where SPID = pg_backend_pid() ;
delete from pCST_DepoOperByInstr_Template where SPID = pg_backend_pid() ;
delete from pAPI_ACM_ObjectNTF where SPID = pg_backend_pid() ;


insert into pCST_DepoInstrAccrual_Info
       (spid,objectid)
select pg_backend_pid(), value
  from generate_series(1,2000) as t(value)
;

insert into pCST_DepoOperByInstr_Template
       (spid,objectid,DepoOperID)
select pg_backend_pid()+1, value, rank() over ()
  from generate_series(1,200000) as t(value)
;

-- insert into pCST_DepoOperByInstr_Template
--        (spid,objectid,DepoOperID)
-- select spid, value, rank() over ()
--   from generate_series(1,2000) as t(value), generate_series(1,200) as s(spid)
-- ;

insert into pAPI_ACM_ObjectNTF
       (spid,objectid, protocolid)
select pg_backend_pid(), value, rank() over ()
  from generate_series(1,2000) as t(value)
;

select count(1) from tCSTRelation where RelType = 195 and protocolid < 2001;--195195;

  with X
    as (   delete
             from tCSTRelation
            where RelType = 195195195
        returning * )
select count(1) from X;

drop index if exists test_info_xie1pcst_depoinstraccrual_info;
drop index if exists text_xie1pcst_depooperbyinstr_template;

reindex (verbose) table pcst_depoinstraccrual_info;
reindex (verbose) table pCST_DepoOperByInstr_Template;

create
 index test_info_xie1pcst_depoinstraccrual_info
    on pcst_depoinstraccrual_info (spid,ObjectID);

create
 index text_xie1pcst_depooperbyinstr_template
    on pCST_DepoOperByInstr_Template (spid,ObjectID, DepoOperID);


reindex (verbose) table pcst_depoinstraccrual_info;
reindex (verbose) table pCST_DepoOperByInstr_Template;


-- current statement
EXPLAIN(analyze true, verbose true, buffers true, timing true)
INSERT INTO tCSTRelation
	    (
	        Object1ID,
	        Object2ID,
	        RelType,
	        ProtocolID
	    )
	    SELECT /*+ IndexScan(p pcst_depoinstraccrual_info_xpkpcst_depoinstraccrual_info)
	               IndexScan(t pcst_depooperbyinstr_template_xpkpcst_depooperbyinstr_template)
	               IndexScan(o papi_acm_objectntf_xpkpapi_acm_objectntf) */
	           /*! ForceOrder() */
	           DISTINCT t.ObjectID,
	           t.DepoOperID,
	           195195195,
	           o.ProtocolID
	      FROM pCST_DepoInstrAccrual_Info p
	    INNER JOIN pCST_DepoOperByInstr_Template t
	             ON t.SPID = p.SPID AND t.ObjectID = p.ObjectID AND t.DepoOperID <> 0
	    INNER JOIN pAPI_ACM_ObjectNTF o
	             ON o.SPID = p.SPID AND o.ObjectID = p.ObjectID
	     WHERE p.SPID = pg_backend_pid() --vvar__SPID_CONSTANT AND p.NTFID = 0
;

analyze pCST_DepoInstrAccrual_Info;
analyze pCST_DepoOperByInstr_Template;
analyze pAPI_ACM_ObjectNTF;

delete from pCST_DepoOperByInstr_Template;



    EXPLAIN(analyze true, verbose true, buffers true, timing true)
	INSERT INTO tCSTRelation
	    (
	        Object1ID,
	        Object2ID,
	        RelType,
	        ProtocolID
	    )
	    SELECT

	           DISTINCT t.ObjectID,
	           t.DepoOperID,
	           195195195,
	           o.ProtocolID
	      FROM pCST_DepoInstrAccrual_Info p
		    INNER JOIN pCST_DepoOperByInstr_Template t
	             ON t.SPID = p.SPID
	            AND t.ObjectID = p.ObjectID
               AND t.DepoOperID > 0
	    INNER JOIN pAPI_ACM_ObjectNTF o
	             ON o.SPID = p.SPID
	            AND o.ObjectID = p.ObjectID

	     WHERE p.SPID = pg_backend_pid() --var__SPID_CONSTANT
         AND p.NTFID = 0
;

select count(1) from pCST_DepoOperByInstr_Template;

select 'pcst_depooperbyinstr_template',
       (select count(1) from pcst_depooperbyinstr_template),
       reltuples, relpages, relallvisible from pg_class where relname = 'pcst_depooperbyinstr_template'
union
select  'tcstrelation',
        (select count(1) from tcstrelation),
        reltuples, relpages, relallvisible from pg_class where relname = 'tcstrelation';

analyse tCSTRelation;
analyse pcst_depooperbyinstr_template;

vacuum pcst_depooperbyinstr_template;

select relname,
       last_analyze,
       last_vacuum,
       last_autovacuum,
       last_autoanalyze
  from pg_stat_user_tables where relname in ('pcst_depooperbyinstr_template','tcstrelation') ;



/*+ IndexScan(t text_xie1pcst_depooperbyinstr_template)*/

/*+ IndexScan(p test_info_xie1pcst_depoinstraccrual_info)
	               IndexScan(o papi_acm_objectntf_xpkpapi_acm_objectntf)
	               IndexScan(t text_xie1pcst_depooperbyinstr_template)*/
	           /*! ForceOrder() */
start transaction ;

  with X
    as (   delete
             from tCSTRelation
            where RelType = 195195195
        returning * )
select count(1) from X;

commit;

/*+ IndexScan(p test_info_xie1pcst_depoinstraccrual_info)
	                IndexScan(t pcst_depooperbyinstr_template_xpkpcst_depooperbyinstr_template)
	                IndexScan(o papi_acm_objectntf_xpkpapi_acm_objectntf) */
	           /*! ForceOrder() */



execute idx('pCST_DepoInstrAccrual_Info');
execute idx('papi_acm_objectntf');
execute idx('pAPI_DocDepo_LinkID');

-- #####################################################################################################################


Insert on public.tcstrelation  (cost=29.74..30.75 rows=0 width=0) (actual time=9133.849..9133.864 rows=0 loops=1)
  Buffers: shared hit=298190 dirtied=300 written=39
  ->  Subquery Scan on "*SELECT*"  (cost=29.74..30.75 rows=1 width=172) (actual time=9072.369..9082.262 rows=2000 loops=1)
        Output: "*SELECT*".objectid, "*SELECT*".depooperid, "*SELECT*"."?column?", "*SELECT*".protocolid, '0.0000000000'::dsbigmoney, '1900-01-01 00:00:00'::dsdatetime, ''::dscomment
        Buffers: shared hit=248075
        ->  Unique  (cost=29.74..29.75 rows=1 width=100) (actual time=9072.364..9078.367 rows=2000 loops=1)
              Output: t.objectid, t.depooperid, 195195195, o.protocolid
              Buffers: shared hit=248075
              ->  Sort  (cost=29.74..29.75 rows=1 width=100) (actual time=9072.360..9074.133 rows=2000 loops=1)
                    Output: t.objectid, t.depooperid, 195195195, o.protocolid
                    Sort Key: t.objectid, t.depooperid, o.protocolid
                    Sort Method: quicksort  Memory: 174kB
                    Buffers: shared hit=248075
                    ->  Nested Loop  (cost=0.91..29.64 rows=1 width=100) (actual time=1.468..9066.909 rows=2000 loops=1)
                          Output: t.objectid, t.depooperid, 195195195, o.protocolid
                          Join Filter: ((o.objectid)::numeric = (t.objectid)::numeric)
                          Rows Removed by Join Filter: 3998000
                          Buffers: shared hit=248075
                          ->  Nested Loop  (cost=0.65..25.17 rows=1 width=128) (actual time=0.743..39.611 rows=2000 loops=1)
                                Output: p.objectid, o.protocolid, o.spid, o.objectid
                                Buffers: shared hit=12075
                                ->  Index Scan using pcst_depoinstraccrual_info_xpkpcst_depoinstraccrual_info on public.pcst_depoinstraccrual_info p  (cost=0.26..3.46 rows=1 width=64) (actual time=0.711..5.016 rows=2000 loops=1)
                                      Output: p.spid, p.finoperid, p.currentstateid, p.objectid, p.targetstateid, p.linktype, p.ntfid, p.ntfmessage, p.date, p.templateid
                                      Index Cond: ((p.spid)::numeric = (pg_backend_pid())::numeric)
                                      Buffers: shared hit=75
                                ->  Index Only Scan using papi_acm_objectntf_xpkpapi_acm_objectntf on public.papi_acm_objectntf o  (cost=0.40..11.71 rows=10 width=96) (actual time=0.010..0.012 rows=1 loops=2000)
                                      Output: o.spid, o.objectid, o.protocolid
                                      Index Cond: ((o.spid = (pg_backend_pid())::numeric) AND (o.objectid = (p.objectid)::numeric))
                                      Heap Fetches: 6000
                                      Buffers: shared hit=12000
                          ->  Index Scan using pcst_depooperbyinstr_template_xpkpcst_depooperbyinstr_template on public.pcst_depooperbyinstr_template t
                                (cost=0.26..3.47 rows=1 width=96) (actual time=0.586..2.722 rows=2000 loops=2000)
                                Output: t.spid, t.linkid, t.branchid, t.securityid, t.objectid, t.finoperid, t.depooperid, t.templateid, t.tnumber, t.tconditions, t.tconditionsvalue, t.tinitiator, t.tcomment, t.tfinoperid, t.ntfid, t.ntfmessage, t.formmethod, t.number, t.date, t.typeid, t.tstatus, t.ownerid, t.accountid, t.subaccountid, t.linktype, t.entrydate
                                Index Cond: ((t.spid)::numeric = (pg_backend_pid())::numeric)
                                Filter: ((t.depooperid)::numeric > '0'::numeric)
                                Buffers: shared hit=236000
Query Identifier: 5498441095489027343
Planning Time: 0.603 ms
Execution Time: 9134.085 ms






Insert on public.tcstrelation  (cost=545920.06..545921.08 rows=0 width=0) (actual time=113.228..113.243 rows=0 loops=1)
  Buffers: shared hit=80133 dirtied=31 written=31
  ->  Subquery Scan on "*SELECT*"  (cost=545920.06..545921.08 rows=1 width=172) (actual time=49.034..59.099 rows=2000 loops=1)
        Output: "*SELECT*".objectid, "*SELECT*".depooperid, "*SELECT*"."?column?", "*SELECT*".protocolid, '0.0000000000'::dsbigmoney, '1900-01-01 00:00:00'::dsdatetime, ''::dscomment
        Buffers: shared hit=28043
        ->  Unique  (cost=545920.06..545920.08 rows=1 width=100) (actual time=49.031..55.265 rows=2000 loops=1)
              Output: t.objectid, t.depooperid, 195195195, o.protocolid
              Buffers: shared hit=28043
              ->  Sort  (cost=545920.06..545920.07 rows=1 width=100) (actual time=49.028..50.876 rows=2000 loops=1)
                    Output: t.objectid, t.depooperid, 195195195, o.protocolid
                    Sort Key: t.objectid, t.depooperid, o.protocolid
                    Sort Method: quicksort  Memory: 174kB
                    Buffers: shared hit=28043
                    ->  Nested Loop  (cost=0.98..545919.96 rows=1 width=100) (actual time=0.090..46.582 rows=2000 loops=1)
                          Output: t.objectid, t.depooperid, 195195195, o.protocolid
                          Buffers: shared hit=28043
                          ->  Nested Loop  (cost=0.69..545436.39 rows=1 width=128) (actual time=0.070..25.498 rows=2000 loops=1)
                                Output: p.objectid, o.protocolid, o.spid, o.objectid
                                Buffers: shared hit=18033
                                ->  Index Scan using test_info_xie1pcst_depoinstraccrual_info on public.pcst_depoinstraccrual_info p  (cost=0.29..24456.39 rows=24000 width=64) (actual time=0.043..4.372 rows=2000 loops=1)
                                      Output: p.spid, p.finoperid, p.currentstateid, p.objectid, p.targetstateid, p.linktype, p.ntfid, p.ntfmessage, p.date, p.templateid
                                      Index Cond: ((p.spid)::numeric = (pg_backend_pid())::numeric)
                                      Buffers: shared hit=6033
                                ->  Index Scan using papi_acm_objectntf_xpkpapi_acm_objectntf on public.papi_acm_objectntf o  (cost=0.40..11.71 rows=10 width=96) (actual time=0.006..0.007 rows=1 loops=2000)
                                      Output: o.spid, o.objectid, o.protocolid, o.notificationid, o.ntfmessage
                                      Index Cond: (((o.spid)::numeric = (pg_backend_pid())::numeric) AND ((o.objectid)::numeric = (p.objectid)::numeric))
                                      Buffers: shared hit=12000
                          ->  Index Scan using text_xie1pcst_depooperbyinstr_template on public.pcst_depooperbyinstr_template t  (cost=0.29..243.57 rows=240 width=96) (actual time=0.006..0.007 rows=1 loops=2000)
                                Output: t.spid, t.linkid, t.branchid, t.securityid, t.objectid, t.finoperid, t.depooperid, t.templateid, t.tnumber, t.tconditions, t.tconditionsvalue, t.tinitiator, t.tcomment, t.tfinoperid, t.ntfid, t.ntfmessage, t.formmethod, t.number, t.date, t.typeid, t.tstatus, t.ownerid, t.accountid, t.subaccountid, t.linktype, t.entrydate
                                Index Cond: (((t.spid)::numeric = (pg_backend_pid())::numeric) AND ((t.objectid)::numeric = (o.objectid)::numeric) AND ((t.depooperid)::numeric > '0'::numeric))
                                Buffers: shared hit=10010
Query Identifier: 5498441095489027343
Planning Time: 0.605 ms
Execution Time: 113.329 ms





select set_config('random_page_cost', '1.0', false);
select set_config('cpu_tuple_cost', '1.1', false);
select set_config('cpu_operator_cost', '0.0025', false);





seq_page_cost,1
random_page_cost,4
cpu_tuple_cost,0.01
cpu_index_tuple_cost,0.005
cpu_operator_cost,0.0025
parallel_setup_cost,1000
parallel_tuple_cost,0.1



select setting, current_setting(setting) value
  from (
         values
           ('seq_page_cost'),
           ('random_page_cost'),
           ('cpu_tuple_cost'),
           ('cpu_index_tuple_cost'),
           ('cpu_operator_cost'),
           ('parallel_setup_cost'),
           ('parallel_tuple_cost')
       ) as t(setting)
;





select setting, current_setting(setting) value
  from (
         values
          -- ('stats_temp_directory'),
           ('track_activities'),
           ('track_counts'),
           ('track_functions'),
           ('track_io_timing')
       ) as t(setting)
;



select * from pg_stat_user_tables where relname in ('pcst_depooperbyinstr_template','tcstrelation') ;


select * from pg_stats where pg_stats.tablename in ('pcst_depooperbyinstr_template','tcstrelation') ;


select name, setting
  from pg_settings
 where name like '%vacuum%' or name = 'track_counts'
 order by 1






