function requireUser(req, res, next) {
  if (!req.user) {
    res.statusCode = 401;
    res.end(JSON.stringify({ error: 'login required' }));
    return;
  }
  next();
}

module.exports = { requireUser };
