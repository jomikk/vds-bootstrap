

create schema algorifm;

select current_schema();

drop table if exists word;

create table word(i bigint primary key, letter char);

delete from word;
insert into word(i, letter)
values (1,'o'),(2,'o'),(3,'v'),(4,'o'),(5,'0'),(6,'o'),(7,'1'),(8,'o');

select * from word;

select string_agg(letter,'') from (select letter from word order by i) as tab;

drop table if exists l_rule;
create table l_rule(id int, i int, letter char);

insert into l_rule
values (1,1,'o');

insert into l_rule
values (1,2,'0');

insert into l_rule
values (1,3,'o');

insert into l_rule
values (1,4,'o');

drop table if exists r_rule;
create table r_rule(id int, i int, letter char);

insert into r_rule
values (1,1,'o'),(1,2,'o');

select lw.id, lw.val, rw.val
from (
select lr.id, string_agg(lr.letter,'') as val
  from (select id, letter from l_rule where id = 1 order by i) as lr
group by lr.id) lw
inner join (
select rr.id, string_agg(rr.letter,'') as val
  from (select id, letter from r_rule where id = 1 order by i) as rr
group by rr.id) rw
on lw.id = rw.id;


select  pg1.i, pg1.ir
from (
select w.i as i, lr.i as ir
  from word w
 inner join l_rule lr on w.letter = lr.letter
 where lr.id = 1) pg1,
(
select w.i as i, lr.i as ir
  from word w
 inner join l_rule lr on w.letter = lr.letter
 where lr.id = 1) pg2
where (pg1.i + 1  = pg2.i and  pg2.ir - 1 = pg1.ir)
union
select pg1.i, pg1.ir
from (
select w.i as i, lr.i as ir
  from word w
 inner join l_rule lr on w.letter = lr.letter
 where lr.id = 1) pg1,
(
select w.i as i, lr.i as ir
  from word w
 inner join l_rule lr on w.letter = lr.letter
 where lr.id = 1) pg2
where (pg1.i - 1  = pg2.i and pg2.ir + 1 = pg1.ir)



