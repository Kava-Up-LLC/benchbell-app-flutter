// ---- shop
// In:  { device_id, action: "create" | "get", name? }
// Out: { ok, shop: { id, name } } · NOT_FOUND (get, no shop on this phone yet)
// One shop per shop phone (spec §2 rule 2). Creating again from the same phone is a no-op: same shop back.

const SHOP_OF_DEVICE = 'SELECT id, name FROM shops WHERE device_id = ?';

const create = async (ctx, b) => {
  const name = oneLine(b.name, 1, 40);
  if (!name) return fail('BAD_INPUT');
  const [, found] = await batch(ctx, [
    [`INSERT INTO shops (id, name, device_id, created_at) VALUES (?, ?, ?, ${NOW})
      ON CONFLICT (device_id) DO NOTHING`, [randomUUID(), name, b.device_id]],
    [SHOP_OF_DEVICE, [b.device_id]],
  ]);
  const [shop] = rowsOf(found);
  return shop ? { ok: true, shop: { id: shop.id, name: shop.name } } : fail('NOT_FOUND');
};

const get = async (ctx, b) => {
  const [shop] = await q(ctx, SHOP_OF_DEVICE, [b.device_id]);
  return shop ? { ok: true, shop: { id: shop.id, name: shop.name } } : fail('NOT_FOUND');
};

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id)) return fail('BAD_INPUT');
  switch (b.action) {
    case 'create': return create(ctx, b);
    case 'get': return get(ctx, b);
    default: return fail('BAD_INPUT');
  }
};
