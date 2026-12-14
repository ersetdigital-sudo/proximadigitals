create table public.valoris_products (
  kind text not null, service_id text not null, pid text not null,
  service_name text not null, name text not null,
  price integer not null check (price > 0), active boolean not null default true,
  primary key (kind, service_id, pid)
);
create table public.valoris_orders (
  id text primary key, kind text not null, service_id text not null, service_name text not null,
  product_id text not null, product_name text not null, targets jsonb not null,
  subtotal integer not null, fee integer not null, total integer not null,
  status text not null default 'Menunggu Pembayaran'
    check (status in ('Menunggu Pembayaran','Diproses','Berhasil','Gagal','Dibatalkan')),
  created_at timestamptz not null default now(), expires_at timestamptz not null default now() + interval '24 hours',
  paid_at timestamptz, done_at timestamptz, note text
);
create index valoris_orders_created_idx on public.valoris_orders (created_at desc);
create table public.valoris_admins (user_id uuid primary key references auth.users(id) on delete cascade);

alter table public.valoris_products enable row level security;
alter table public.valoris_orders enable row level security;
alter table public.valoris_admins enable row level security;
revoke all on public.valoris_products, public.valoris_orders, public.valoris_admins from anon, authenticated;

create function public.valoris_is_admin() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.valoris_admins where user_id = auth.uid()) $$;
create policy admin_read on public.valoris_orders for select to authenticated using (public.valoris_is_admin());
create policy admin_update on public.valoris_orders for update to authenticated using (public.valoris_is_admin()) with check (public.valoris_is_admin());
grant select on public.valoris_orders to authenticated;
grant update (status, note, done_at) on public.valoris_orders to authenticated;

create function public.valoris_order_json(o public.valoris_orders) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('id',o.id,'kind',o.kind,'serviceId',o.service_id,'serviceName',o.service_name,
    'productId',o.product_id,'productName',o.product_name,'targets',o.targets,'subtotal',o.subtotal,'fee',o.fee,'total',o.total,
    'methodId','qris','methodName','QRIS','status',o.status,'note',o.note,
    'createdAt',(extract(epoch from o.created_at)*1000)::bigint,'expiresAt',(extract(epoch from o.expires_at)*1000)::bigint,
    'paidAt',(extract(epoch from o.paid_at)*1000)::bigint,'processingAt',(extract(epoch from o.paid_at)*1000)::bigint,
    'doneAt',(extract(epoch from o.done_at)*1000)::bigint) $$;

-- price and fee are always computed here; nothing money-related is accepted from the browser
create function public.valoris_create_order(p_kind text, p_service text, p_product text, p_targets jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare pr public.valoris_products; o public.valoris_orders; v_fee integer;
begin
  select * into pr from public.valoris_products where kind = p_kind and service_id = p_service and pid = p_product and active;
  if not found then raise exception 'Produk tidak ditemukan.'; end if;
  if p_targets is null or jsonb_typeof(p_targets) <> 'array' or jsonb_array_length(p_targets) not between 1 and 4
     or length(p_targets::text) > 800
     or exists (select 1 from jsonb_array_elements(p_targets) t where coalesce(trim(t->>'label'),'') = '' or coalesce(trim(t->>'value'),'') = '')
  then raise exception 'Data tujuan tidak valid.'; end if;
  -- shortcut: global flood cap, switch to per-IP limiting if real traffic ever reaches it
  if (select count(*) from public.valoris_orders where status = 'Menunggu Pembayaran' and created_at > now() - interval '1 hour') >= 200
  then raise exception 'Sedang terlalu ramai, coba lagi nanti.'; end if;
  v_fee := 0; -- tanpa biaya admin
  insert into public.valoris_orders (id, kind, service_id, service_name, product_id, product_name, targets, subtotal, fee, total)
  values ('VLS' || to_char(now() at time zone 'Asia/Jakarta','YYMMDD') || upper(substr(replace(gen_random_uuid()::text,'-',''),1,10)),
          pr.kind, pr.service_id, pr.service_name, pr.pid, pr.name, p_targets, pr.price, v_fee, pr.price + v_fee)
  returning * into o;
  return public.valoris_order_json(o);
end $$;

create function public.valoris_get_order(p_id text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare o public.valoris_orders;
begin
  update public.valoris_orders set status = 'Dibatalkan', done_at = expires_at, note = 'Melewati batas waktu pembayaran.'
   where id = upper(p_id) and status = 'Menunggu Pembayaran' and expires_at <= now();
  select * into o from public.valoris_orders where id = upper(p_id);
  if not found then return null; end if;
  return public.valoris_order_json(o);
end $$;

-- the customer only reports "paid"; success is set by an admin after checking the money arrived
create function public.valoris_pay_order(p_id text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare o public.valoris_orders;
begin
  update public.valoris_orders set status = 'Diproses', paid_at = now()
   where id = upper(p_id) and status = 'Menunggu Pembayaran' and expires_at > now() returning * into o;
  if not found then raise exception 'Pesanan ini tidak bisa dibayar lagi.'; end if;
  return public.valoris_order_json(o);
end $$;

create function public.valoris_cancel_order(p_id text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare o public.valoris_orders;
begin
  update public.valoris_orders set status = 'Dibatalkan', done_at = now()
   where id = upper(p_id) and status = 'Menunggu Pembayaran' returning * into o;
  if not found then raise exception 'Pesanan ini tidak bisa dibatalkan.'; end if;
  return public.valoris_order_json(o);
end $$;

revoke execute on function public.valoris_is_admin(), public.valoris_order_json(public.valoris_orders), public.valoris_create_order(text,text,text,jsonb), public.valoris_get_order(text), public.valoris_pay_order(text), public.valoris_cancel_order(text) from public, anon, authenticated;
grant execute on function public.valoris_create_order(text,text,text,jsonb), public.valoris_get_order(text), public.valoris_pay_order(text), public.valoris_cancel_order(text) to anon, authenticated;
grant execute on function public.valoris_is_admin() to authenticated;

grant select on public.valoris_products to anon, authenticated;
grant update (price, active) on public.valoris_products to authenticated;
create policy products_read on public.valoris_products for select to anon, authenticated using (true);
create policy products_admin_update on public.valoris_products for update to authenticated using (public.valoris_is_admin()) with check (public.valoris_is_admin());

create table public.valoris_settings (key text primary key check (key in ('qris_url','whatsapp','email')), value text not null default '' check (length(value) <= 500));
alter table public.valoris_settings enable row level security;
revoke all on public.valoris_settings from anon, authenticated;
grant select on public.valoris_settings to anon, authenticated;
grant insert, update on public.valoris_settings to authenticated;
create policy settings_read on public.valoris_settings for select to anon, authenticated using (true);
create policy settings_admin_insert on public.valoris_settings for insert to authenticated with check (public.valoris_is_admin());
create policy settings_admin_update on public.valoris_settings for update to authenticated using (public.valoris_is_admin()) with check (public.valoris_is_admin());

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('valoris', 'valoris', true, 2097152, array['image/png','image/jpeg','image/webp']);
create policy valoris_brand_admin_insert on storage.objects for insert to authenticated with check (bucket_id = 'valoris' and public.valoris_is_admin());


-- cost is admin-only (products is public); admin can add nominals
create table public.valoris_product_costs (kind text, service_id text, pid text, cost integer not null check (cost > 0),
  primary key (kind, service_id, pid), foreign key (kind, service_id, pid) references public.valoris_products on delete cascade);
alter table public.valoris_product_costs enable row level security;
revoke all on public.valoris_product_costs from anon, authenticated;
grant select, insert, update, delete on public.valoris_product_costs to authenticated;
create policy costs_admin on public.valoris_product_costs for all to authenticated using (public.valoris_is_admin()) with check (public.valoris_is_admin());
grant insert on public.valoris_products to authenticated;
create policy products_admin_insert on public.valoris_products for insert to authenticated with check (public.valoris_is_admin() and length(name) between 1 and 80);

-- katalog awal sama dengan Solviora; admin dijadikan setelah Add user di Supabase
insert into public.valoris_products select * from public.solviora_products;
insert into public.valoris_product_costs select * from public.solviora_product_costs;
insert into public.valoris_admins select id from auth.users where email = 'admin@valorisdigitals.com' and email_confirmed_at is not null;
