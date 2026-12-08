import { SignOptions } from "jsonwebtoken";
import { JwtAdapter } from "../../core/config";
import { TokenSigner } from "../../domain";

export class JwtTokenSigner implements TokenSigner {
  async sign(
    payload: object,
    expiresIn?: string | number
  ): Promise<string | null> {
    return JwtAdapter.generateToken(
      payload,
      expiresIn as SignOptions["expiresIn"]
    );
  }
}
