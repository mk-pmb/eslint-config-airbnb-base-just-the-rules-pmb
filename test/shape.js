const eeq = require('assert').strictEqual;

const rules = require('..');

function shape(x) {
  if (Array.isArray(x)) { return x.length; }
  return Object.keys(x).sort().join(' ');
}

eeq(shape(rules), 'extends parserOptions rules');
eeq(shape(rules.extends), 8);
eeq(shape(rules.parserOptions), 'ecmaVersion sourceType');
eeq(shape(rules.rules), '');

console.info('+OK shape test passed.');
