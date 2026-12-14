module.exports = function requireTenant(req, res, next) {
  const tenant = req.get('x-tenant');
  if (!tenant) {
    return res.status(400).json({ error: 'x-tenant header is required' });
  }
  req.tenant = tenant.trim().toLowerCase();
  next();
};
