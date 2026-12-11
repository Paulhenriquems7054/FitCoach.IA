/** Prelúdio Jest: builds development de React incluem `act`; production não. */
process.env.NODE_ENV = 'development';

const React = require('react');
if (typeof React.act !== 'function' && typeof require('react').act === 'function') {
  React.act = require('react').act;
}
globalThis.IS_REACT_ACT_ENVIRONMENT = true;