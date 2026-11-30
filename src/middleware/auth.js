function requireCustomer(req, res, next) {
  if (!req.session.accountNumber) {
    req.flash("error", "Please log in to continue.");
    return res.redirect("/");
  }
  return next();
}

function requireAdmin(req, res, next) {
  if (!req.session.isAdmin) {
    req.flash("error", "Manager login required.");
    return res.redirect("/admin-login");
  }
  return next();
}

module.exports = { requireCustomer, requireAdmin };
