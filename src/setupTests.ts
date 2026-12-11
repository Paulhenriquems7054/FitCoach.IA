import '@testing-library/jest-dom';
import * as React from 'react';
import { act } from 'react';

/** React 19 + Testing Library */
// @ts-expect-error — flag reconhecida pelo react-dom/test-utils
globalThis.IS_REACT_ACT_ENVIRONMENT = true;

if (typeof (React as { act?: typeof act }).act !== 'function') {
  (React as { act: typeof act }).act = act;
}
