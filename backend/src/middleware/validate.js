const { validationResult } = require('express-validator');
const AppError = require('../utils/AppError');

module.exports = (req, _res, next) => {
  const result = validationResult(req);
  if (result.isEmpty()) return next();
  const message = result.array().map((e) => `${e.path}: ${e.msg}`).join('; ');
  next(new AppError(message, 422));
};
