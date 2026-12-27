/** Two small calculations that every part of the picture needs. */

/**
 * A number on the way from one to another.
 *
 * @param {number} first the number at the start of the way
 * @param {number} second the number at its end
 * @param {number} share how much of the way is done, from 0 to 1
 * @returns {number} the number there
 */
export function mix(first, second, share) {
  return first + (second - first) * share;
}

/**
 * The nearest number within two limits.
 *
 * @param {number} value the number
 * @param {number} least the lower limit
 * @param {number} most the upper limit
 * @returns {number} the number, or the limit that it passed
 */
export function clamp(value, least, most) {
  return Math.min(Math.max(value, least), most);
}
