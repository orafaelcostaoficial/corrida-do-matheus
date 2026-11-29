-- Corrida do Matheus — placar online
-- Fica no MESMO projeto Supabase d'A Jornada, em tabelas próprias (corrida_*), sem tocar nas tabelas d'A Jornada.
-- Rodar inteiro no SQL Editor do projeto. Pode rodar de novo sem quebrar (idempotente).
--
-- Modelo:
--   corrida_pilotos  = um por celular (login anônimo do Supabase). Só apelido, mascote e cor. Nada de nome real.
--   corrida_recordes = a melhor marca de cada piloto em cada placar.
--       enduro      km (maior é melhor)
--       fase:N      tempo em segundos na fase N da Corrida (menor é melhor)
--       livre:N     pontos no Estilo Livre, mapa N (maior é melhor)
--       desafio:XXX tempo em segundos na pista desafio XXX (menor é melhor)
--       semana:AAAA-SS  tempo na pista do Desafio da Semana (menor é melhor; muda toda segunda)
--       park        estrelas no Estacionamento (maior é melhor)
--       cross       estrelas no Cruzamento (maior é melhor)
--   corrida_desafios = pistas criadas no editor e compartilhadas para todo mundo correr.
--
-- O app só fala com o banco pelas funções abaixo (as tabelas não têm acesso direto).
-- Pré-requisito (já ligado para A Jornada): Authentication → "Allow anonymous sign-ins".

create extension if not exists pgcrypto;

create table if not exists public.corrida_pilotos (
  user_id uuid primary key references auth.users on delete cascade,
  apelido text not null,
  mascote text not null default 'capacete',
  cor text not null default '#e53935',
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create table if not exists public.corrida_recordes (
  user_id uuid not null references public.corrida_pilotos on delete cascade,
  placar text not null,
  valor numeric not null,
  nivel int,
  atualizado_em timestamptz not null default now(),
  primary key (user_id, placar)
);
-- v2: trajeto do recorde (fantasma) nas corridas: fase, desafio e semana
alter table public.corrida_recordes add column if not exists fantasma jsonb;
create index if not exists corrida_recordes_placar on public.corrida_recordes (placar, valor);

create table if not exists public.corrida_desafios (
  codigo text primary key,
  dono uuid references public.corrida_pilotos on delete set null,
  nome text not null,
  tema text not null,
  largura int not null,
  pts jsonb not null,
  criado_em timestamptz not null default now()
);
create index if not exists corrida_desafios_data on public.corrida_desafios (criado_em desc);

alter table public.corrida_pilotos enable row level security;
alter table public.corrida_recordes enable row level security;
alter table public.corrida_desafios enable row level security;
-- sem policies: ninguém lê/escreve as tabelas direto; tudo passa pelas funções (security definer)

-- ---------- regras ----------
create or replace function public.corrida_menor_melhor(p text) returns boolean
language sql immutable as $$ select p like 'fase:%' or p like 'desafio:%' or p like 'semana:%' $$;

create or replace function public.corrida_placar_ok(p text, v numeric) returns boolean
language sql immutable as $$
  select case
    when p = 'enduro' then v > 0 and v <= 400
    when p ~ '^fase:[0-9]{1,2}$' then v >= 15 and v <= 1200
    when p ~ '^livre:[0-9]{1,2}$' then v > 0 and v <= 200000
    when p ~ '^desafio:[A-Z0-9]{6}$' then v >= 10 and v <= 1200
    when p ~ '^semana:[0-9]{4}-[0-9]{2}$' then v >= 10 and v <= 1200
    when p = 'park' then v > 0 and v <= 200
    when p = 'cross' then v > 0 and v <= 60
    else false end
$$;

create or replace function public.corrida_apelido_ok(a text) returns boolean
language plpgsql immutable as $$
declare s text := lower(translate(a, 'ÁÀÂÃÉÊÍÓÔÕÚÜÇ013457@$', 'aaaaeeiooouucoieastas'));
begin
  if a !~ '^[A-Z0-9ÁÀÂÃÉÊÍÓÔÕÚÜÇ ._-]{2,14}$' then return false; end if;
  -- palavrões e ofensas comuns (lista curta; o Rafael apaga qualquer apelido pelo painel)
  if s ~ '(porra|caralh|merda|bosta|buceta|boceta|cuzao|cusao|viado|piroca|fdp|vtnc|pqp|otari|imbecil|retardad|vagabund|arrombad|babaca|desgraca|hitler|nazi|porn|xxx|cacete)' then return false; end if;
  if s ~ '\m(puta|puto|putas|bicha|foda|fode|sexo|sexy|corno|rola|pinto|peito|bunda|idiota|safado|safada|trouxa|cu)\M' then return false; end if;
  return true;
end $$;

-- ---------- piloto ----------
create or replace function public.corrida_salvar_piloto(p_apelido text, p_mascote text, p_cor text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare a text := upper(btrim(regexp_replace(coalesce(p_apelido,''), '\s+', ' ', 'g')));
begin
  if auth.uid() is null then raise exception 'sem_login'; end if;
  if not corrida_apelido_ok(a) then return jsonb_build_object('ok', false, 'erro', 'apelido'); end if;
  if p_mascote !~ '^[a-z]{2,12}$' then p_mascote := 'capacete'; end if;
  if p_cor !~ '^#[0-9a-fA-F]{6}$' then p_cor := '#e53935'; end if;
  insert into corrida_pilotos (user_id, apelido, mascote, cor) values (auth.uid(), a, p_mascote, p_cor)
  on conflict (user_id) do update set apelido = excluded.apelido, mascote = excluded.mascote, cor = excluded.cor, atualizado_em = now();
  return jsonb_build_object('ok', true, 'apelido', a);
end $$;

-- ---------- recordes ----------
-- envia uma marca; o banco só troca se for melhor que a guardada
drop function if exists public.corrida_enviar(text, numeric, int);
create or replace function public.corrida_enviar(p_placar text, p_valor numeric, p_nivel int default null, p_fantasma jsonb default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare menor boolean := corrida_menor_melhor(p_placar); atual numeric; melhorou boolean := false;
begin
  -- fantasma só nas corridas e com tamanho limitado
  if p_fantasma is not null and (p_placar !~ '^(fase|desafio|semana):' or jsonb_typeof(p_fantasma) <> 'object' or length(p_fantasma::text) > 60000) then
    p_fantasma := null; end if;
  if auth.uid() is null then raise exception 'sem_login'; end if;
  if not exists (select 1 from corrida_pilotos where user_id = auth.uid()) then return jsonb_build_object('ok', false, 'erro', 'sem_piloto'); end if;
  if not corrida_placar_ok(p_placar, p_valor) then return jsonb_build_object('ok', false, 'erro', 'valor'); end if;
  if p_placar like 'desafio:%' and not exists (select 1 from corrida_desafios where codigo = substr(p_placar, 9)) then
    return jsonb_build_object('ok', false, 'erro', 'desafio'); end if;
  select valor into atual from corrida_recordes where user_id = auth.uid() and placar = p_placar;
  if atual is null or (menor and p_valor < atual) or (not menor and p_valor > atual) then
    insert into corrida_recordes (user_id, placar, valor, nivel, fantasma) values (auth.uid(), p_placar, round(p_valor, 2), p_nivel, p_fantasma)
    on conflict (user_id, placar) do update set valor = excluded.valor, nivel = excluded.nivel, fantasma = excluded.fantasma, atualizado_em = now();
    melhorou := true;
  elsif p_fantasma is not null and p_valor = atual then
    update corrida_recordes set fantasma = p_fantasma where user_id = auth.uid() and placar = p_placar and fantasma is null;
  end if;
  return jsonb_build_object('ok', true, 'melhorou', melhorou);
end $$;

-- envia várias marcas de uma vez: [{"p":"enduro","v":3.2,"n":3}, ...]
create or replace function public.corrida_enviar_varios(p_lista jsonb)
returns int language plpgsql security definer set search_path = public as $$
declare e jsonb; n int := 0; r jsonb;
begin
  if jsonb_typeof(p_lista) <> 'array' or jsonb_array_length(p_lista) > 60 then return 0; end if;
  for e in select * from jsonb_array_elements(p_lista) loop
    begin
      r := corrida_enviar(e->>'p', (e->>'v')::numeric, nullif(e->>'n','')::int, e->'f');
      if (r->>'melhorou')::boolean then n := n + 1; end if;
    exception when others then null;
    end;
  end loop;
  return n;
end $$;

-- top 50 do placar + a minha posição (se eu estiver fora do top)
-- v3: no fim, os pilotos que ainda não têm marca nesse placar (pos e valor nulos), para todo mundo aparecer
drop function if exists public.corrida_ranking(text);
create or replace function public.corrida_ranking(p_placar text)
returns table (pos bigint, apelido text, mascote text, cor text, valor numeric, nivel int, eu boolean)
language sql stable security definer set search_path = public as $$
  with r as (
    select rank() over (order by case when corrida_menor_melhor(p_placar) then x.valor else -x.valor end, x.atualizado_em) as pos,
           p.apelido, p.mascote, p.cor, x.valor, x.nivel, x.user_id = auth.uid() as eu
    from corrida_recordes x join corrida_pilotos p using (user_id)
    where x.placar = p_placar),
  sem as (
    select null::bigint as pos, p.apelido, p.mascote, p.cor, null::numeric as valor, null::int as nivel, p.user_id = auth.uid() as eu
    from corrida_pilotos p
    where not exists (select 1 from corrida_recordes x where x.user_id = p.user_id and x.placar = p_placar)
    order by p.user_id = auth.uid() desc, p.atualizado_em desc
    limit 30)
  select * from (select * from r where pos <= 50 or eu) a
  union all
  select * from sem
  order by pos nulls last, eu desc, apelido
$$;

-- resumo para a tela inicial do placar: quantos jogadores em cada placar e a minha posição
create or replace function public.corrida_resumo()
returns table (placar text, jogadores bigint, minha_pos bigint)
language sql stable security definer set search_path = public as $$
  with r as (
    select x.placar, x.user_id,
           rank() over (partition by x.placar order by case when corrida_menor_melhor(x.placar) then x.valor else -x.valor end, x.atualizado_em) as pos
    from corrida_recordes x)
  select placar, count(*), max(case when user_id = auth.uid() then pos end) from r group by placar
$$;

-- fantasma para correr contra: o piloto logo acima de mim no placar (ou o 1º, se eu ainda não tenho marca);
-- se eu já sou o 1º, devolve o meu próprio recorde
create or replace function public.corrida_fantasma(p_placar text)
returns jsonb language sql stable security definer set search_path = public as $$
  with r as (
    select x.user_id, x.valor, x.fantasma, p.apelido, p.mascote, p.cor,
           rank() over (order by case when corrida_menor_melhor(p_placar) then x.valor else -x.valor end, x.atualizado_em) as pos
    from corrida_recordes x join corrida_pilotos p using (user_id)
    where x.placar = p_placar and x.fantasma is not null),
  eu as (select pos from r where user_id = auth.uid())
  select to_jsonb(t) - 'user_id' - 'pos' from (
    select * from r
    order by case
      when (select pos from eu) is null then pos
      when user_id = auth.uid() and (select pos from eu) = 1 then 0
      when pos < (select pos from eu) then (select pos from eu) - pos
      else 1000 + pos end
    limit 1) t
$$;

-- ---------- pistas desafio ----------
create or replace function public.corrida_criar_desafio(p_nome text, p_tema text, p_largura int, p_pts jsonb)
returns text language plpgsql security definer set search_path = public as $$
declare c text; n int; e jsonb; nome text := upper(btrim(coalesce(p_nome,'')));
begin
  if auth.uid() is null then raise exception 'sem_login'; end if;
  if not exists (select 1 from corrida_pilotos where user_id = auth.uid()) then raise exception 'sem_piloto'; end if;
  if (select count(*) from corrida_desafios where dono = auth.uid()) >= 30 then raise exception 'limite'; end if;
  if char_length(nome) < 1 or char_length(nome) > 16 or not corrida_apelido_ok(rpad(nome, 2, '.')) then nome := 'PISTA DESAFIO'; end if;
  if p_tema !~ '^[a-z]{3,10}$' then raise exception 'tema'; end if;
  if p_largura < 90 or p_largura > 220 then raise exception 'largura'; end if;
  if jsonb_typeof(p_pts) <> 'array' then raise exception 'pts'; end if;
  n := jsonb_array_length(p_pts);
  if n < 4 or n > 120 then raise exception 'pts'; end if;
  for e in select * from jsonb_array_elements(p_pts) loop
    if jsonb_typeof(e) <> 'array' or jsonb_array_length(e) <> 2
       or (e->>0)::numeric not between 0 and 3100 or (e->>1)::numeric not between 0 and 3100 then raise exception 'pts'; end if;
  end loop;
  -- mesma pista do mesmo dono? devolve o código que já existe
  select codigo into c from corrida_desafios where dono = auth.uid() and pts = p_pts;
  if c is not null then return c; end if;
  loop
    c := upper(substr(translate(encode(gen_random_bytes(8), 'base64'), '+/=0O1IL', ''), 1, 6));
    exit when char_length(c) = 6 and not exists (select 1 from corrida_desafios where codigo = c);
  end loop;
  insert into corrida_desafios (codigo, dono, nome, tema, largura, pts) values (c, auth.uid(), nome, p_tema, p_largura, p_pts);
  return c;
end $$;

create or replace function public.corrida_desafio(p_codigo text)
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object('codigo', d.codigo, 'nome', d.nome, 'tema', d.tema, 'largura', d.largura, 'pts', d.pts,
                            'autor', coalesce(p.apelido, '?'))
  from corrida_desafios d left join corrida_pilotos p on p.user_id = d.dono
  where d.codigo = upper(p_codigo)
$$;

create or replace function public.corrida_desafios_recentes()
returns table (codigo text, nome text, tema text, autor text, jogadores bigint, meu boolean)
language sql stable security definer set search_path = public as $$
  select d.codigo, d.nome, d.tema, coalesce(p.apelido, '?'),
         (select count(*) from corrida_recordes r where r.placar = 'desafio:' || d.codigo),
         d.dono = auth.uid()
  from corrida_desafios d left join corrida_pilotos p on p.user_id = d.dono
  order by d.criado_em desc limit 40
$$;

-- ---------- privacidade ----------
-- apaga o piloto, os recordes e tira o nome das pistas desafio dele (as pistas continuam para os outros)
create or replace function public.corrida_apagar_meus_dados()
returns void language sql security definer set search_path = public as $$
  delete from corrida_pilotos where user_id = auth.uid()
$$;

-- só quem está logado (inclusive login anônimo) usa as funções
do $$ declare f text; begin
  foreach f in array array['corrida_salvar_piloto(text,text,text)','corrida_enviar(text,numeric,int,jsonb)','corrida_enviar_varios(jsonb)',
    'corrida_ranking(text)','corrida_fantasma(text)','corrida_resumo()','corrida_criar_desafio(text,text,int,jsonb)','corrida_desafio(text)',
    'corrida_desafios_recentes()','corrida_apagar_meus_dados()'] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;
