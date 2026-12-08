/**
 * Puerto de salida: firma de tokens sin acoplar el dominio a JWT u otra librería.
 */
export interface TokenSigner {
  sign(payload: object, expiresIn?: string | number): Promise<string | null>;
}
