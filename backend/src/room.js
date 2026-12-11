export function validateRoom(count,name) {
  return Number.isInteger(count) && count >= 2 && count <= 4 &&
    typeof name === 'string' && name.trim().length > 0 && name.trim().length <= 32;
}
export function validCode(code) { return /^[A-HJ-NP-Z2-9]{8}$/.test(code); }
export function newCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return Array.from(crypto.getRandomValues(new Uint8Array(8)), n => alphabet[n & 31]).join('');
}
export async function hashToken(token) {
  return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(token))), n=>n.toString(16).padStart(2,'0')).join('');
}
