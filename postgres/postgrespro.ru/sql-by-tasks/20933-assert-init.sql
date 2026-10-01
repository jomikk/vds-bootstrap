-- repeat by ~? loops

-- Table for accounting tables with automatic creation of partitions.
CREATE TABLE public.ap_tables (
                                       apt_relname name NOT NULL,
                                       apt_relschema name NOT NULL,
                                       apt_mode int NOT NULL,
                                       CONSTRAINT ap_tables_pk PRIMARY KEY (apt_relname, apt_relschema)
    );

CREATE INDEX ap_tables_apt_relname_apt_relschema_idx ON public.ap_tables USING btree (apt_relname, apt_relschema);

CREATE OR REPLACE FUNCTION public.func1(
    a_relname text,
    a_relschema text,
    a_mode int
    ) RETURNS void AS
$BODY$
DECLARE
  v_count int;
BEGIN
  SELECT 1 INTO v_count;
  IF v_count > 0 THEN
    RAISE EXCEPTION 'exception func1';
  END IF;

  INSERT INTO public.ap_tables(apt_relname, apt_relschema, apt_mode) VALUES (a_relname, a_relschema, a_mode);
END
$BODY$
LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION public._ap_enable_automatic_partition_creation(
    a_relname text,
    a_relschema text,
    a_interval text,
    a_firstval text,
    a_isdate bool
    ) RETURNS void AS
$BODY$
DECLARE
  v_funcname text;
  v_q text;
  v_vname text = a_relname;
  v_tname text = 'real_' || v_vname;
  v_interval text;
BEGIN

  PERFORM public.func1(a_relname, a_relschema, 1);

END
$BODY$
LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION public.ap_enable_automatic_partition_creation(
    a_relname text,
    a_relschema text,
    a_interval text
    ) RETURNS void AS
$BODY$
BEGIN
  IF a_relname IS NULL THEN
    RAISE EXCEPTION 'null table name';
  END IF;

  IF a_relschema IS NULL THEN
    RAISE EXCEPTION 'null table schema';
  END IF;

  IF a_interval IS NULL THEN
    RAISE EXCEPTION 'null interval';
  END IF;

  PERFORM public._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true);
END
$BODY$
    LANGUAGE plpgsql;