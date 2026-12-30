"""Exercise the migration in a disposable, Unix-socket-only PostgreSQL cluster."""
import hashlib
import json
import os
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess
import tempfile
import uuid

migration = next((Path(__file__).resolve().parents[1] / "supabase/migrations").glob("*_slate_sync.sql"))
a, b = str(uuid.uuid4()), str(uuid.uuid4())
blob = "a" * 64
payload = json.dumps({"version": 1, "film": {"scenes": [], "files": [{"sha256": blob, "size": 4}]}})
checksum = hashlib.sha256(payload.encode()).hexdigest()

def run(*args):
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL)

def sql(query, role=None, success=True):
    if role:
        query = f"set role authenticated; set request.jwt.claim.sub='{role}';" + query
    p = subprocess.run(["psql", "-XAtq", "-h", folder, "-d", "postgres", "-v", "ON_ERROR_STOP=1"],
                       input=query, text=True, capture_output=True)
    assert (p.returncode == 0) == success, p.stderr or p.stdout
    return p.stdout.strip()

def publish(base, key):
    return f"select public.slate_publish({base},'{key}','Mac','{checksum}','{payload}');"

with tempfile.TemporaryDirectory(dir="/private/tmp", prefix="slate-pg-") as folder:
    os.chmod(folder, 0o700)
    data = folder + "/data"
    run("initdb", "-D", data, "--encoding=UTF8", "--locale=C", "--auth-local=trust", "--auth-host=reject")
    run("pg_ctl", "-D", data, "-l", folder+"/local.log", "-o", f"-k {folder} -c listen_addresses=''", "-w", "start")
    try:
        sql(f"""
            create role authenticated; create role anon;
            create schema auth; create schema storage;
            create table auth.users(id uuid primary key);
            insert into auth.users values ('{a}'), ('{b}');
            create function auth.uid() returns uuid language sql stable as
                $$ select current_setting('request.jwt.claim.sub', true)::uuid $$;
            create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint);
            create table storage.objects(bucket_id text,name text,metadata jsonb,primary key(bucket_id,name));
            alter table storage.objects enable row level security;
            grant usage on schema auth,storage to authenticated;
            grant select,insert,update,delete on storage.objects to authenticated;
        """)
        for script in sorted(migration.parent.glob("*.sql")):
            sql(script.read_text())
        sql("set role anon; select public.slate_head()", success=False)
        sql("delete from slate_private.films", a, False)
        first = str(uuid.uuid4())
        sql(publish(0,first), a, False)
        put = f"""insert into storage.objects values ('slate-files','{a}/{blob}','{{"size":4}}');"""
        sql(put,b,False)
        sql(put,a)
        assert sql("select count(*) from storage.objects",b)=="0"
        assert sql("delete from storage.objects returning name",a)==""
        assert sql("update storage.objects set name = name returning name",a)==""
        assert json.loads(sql(publish(0,first),a))["revision"]==1
        assert json.loads(sql(publish(0,first),a))["revision"]==1
        assert json.loads(sql(publish(0,uuid.uuid4()),a))["conflict"]
        assert sql("select count(*) from slate_private.films",b)=="0"
        assert sql("update slate_private.films set revision=99 returning revision",b)==""
        assert sql("select public.slate_head()",b)=="{}"
        assert sql("select public.slate_read(1)",b)=="{}"
        assert json.loads(sql("select public.slate_read(1)",a))["payload"]==payload
        with ThreadPoolExecutor(max_workers=2) as pool:
            results=list(pool.map(lambda _: json.loads(sql(publish(1,uuid.uuid4()),a)),range(2)))
        assert sum(r.get("revision")==2 for r in results)==1
        assert sum(r.get("conflict",False) for r in results)==1
        assert json.loads(sql("select public.slate_head()",a))["revision"]==2
        print("Passed local PostgreSQL migration, owner isolation, immutable file policies, missing files, replay and concurrent publish.")
    finally:
        run("pg_ctl","-D",data,"-m","fast","-w","stop")
