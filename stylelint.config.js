/**
 * The rules of stylelint-config-standard, and those against needless and surprising code that it
 * leaves out. Each finding fails the check.
 */
export default {
  extends: ['stylelint-config-standard'],
  reportDescriptionlessDisables: true,
  reportInvalidScopeDisables: true,
  reportNeedlessDisables: true,
  reportUnscopedDisables: true,
  rules: {
    'color-named': 'never',
    'declaration-no-important': true,
    'declaration-property-value-no-unknown': true,
    'font-weight-notation': 'numeric',
    'function-url-no-scheme-relative': true,
    'max-nesting-depth': 1,
    'no-unknown-animations': true,
    'no-unknown-custom-media': true,
    'no-unknown-custom-properties': true,
    'selector-max-compound-selectors': 3,
    'selector-max-id': 0,
    'selector-max-universal': 1,
    // The rule for values above looks neither into a custom property nor into calc() or clamp().
    'color-no-invalid-hex': true,
    'function-no-unknown': true,
    'unit-no-unknown': true,
  },
};
