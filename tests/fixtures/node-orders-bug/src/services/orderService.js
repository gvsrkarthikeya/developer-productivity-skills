const orders = [
  { id: 1, tenant: 'acme', status: 'OPEN', total: 120 },
  { id: 2, tenant: 'acme', status: 'OPEN', total: 75 },
  { id: 3, tenant: 'acme', status: 'CLOSED', total: 40 },
  { id: 4, tenant: 'acme', status: 'OPEN', total: 310 },
  { id: 5, tenant: 'globex', status: 'OPEN', total: 90 },
];

function list({ tenant, status, page, pageSize }) {
  const filtered = orders.filter(
    (o) =>
      o.tenant === tenant &&
      (!status || o.status.toLowerCase() === status.toLowerCase()),
  );
  const start = page * pageSize;
  const items = filtered.slice(start, start + pageSize);
  console.log(
    `list tenant=${tenant} status=${status} page=${page} pageSize=${pageSize} ` +
      `total=${filtered.length} start=${start} returned=${items.length}`,
  );
  return { items, total: filtered.length };
}

module.exports = { list };
