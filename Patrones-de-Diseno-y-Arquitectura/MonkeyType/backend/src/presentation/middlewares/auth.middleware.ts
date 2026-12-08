import { NextFunction, Request, Response } from "express";
import { JwtAdapter } from "../../core/config";
import { UserModel } from "../../infrastructure/persistence/mongodb";


export class AuthMiddleware {

  static validateJWT = async (request: Request, response: Response, next: NextFunction) => {

    const authorization = request.header('Authorization');
    if (!authorization) return response.status(401).json({ error: 'No token provided' });
    if (!authorization.startsWith('Bearer ')) return response.status(401).json({ error: 'Invalid Bearer token' });

    const parts = authorization.split(' ');
    const token = (parts.length > 1 ? parts[1] : '') || '';

    try {
      const payload = await JwtAdapter.validateToken<{ id: string }>(token);
      if (!payload) return response.status(401).json({ error: 'Invalid or expired token' });

      const user = await UserModel.findById(payload.id);
      if (!user) return response.status(401).json({ error: 'Invalid token - User not found' });

      (request as { user?: unknown }).user = user;

      next();
    } catch (error) {
      console.error(error);
      response.status(500).json({ error: 'Internal server error' });
    }
  }
}
