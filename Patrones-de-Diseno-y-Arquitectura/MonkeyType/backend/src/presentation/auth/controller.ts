import { Request, Response } from "express";
import {
  AuthRepository,
  CustomError,
  LoginUser,
  LoginUserDto,
  RegisterUser,
  RegisterUserDto,
  TokenSigner,
} from "../../domain";

export class AuthController {
  constructor(
    private readonly authRepository: AuthRepository,
    private readonly tokenSigner: TokenSigner
  ) {}

  private handleError = (error: unknown, response: Response) => {
    if (error instanceof CustomError) {
      return response.status(error.statusCode).json({ error: error.message });
    }

    console.log(error);
    return response.status(500).json({ error: "Internal server error" });
  };

  registerUser = (request: Request, response: Response) => {
    const [error, registerUserDto] = RegisterUserDto.create(request.body);

    if (error) return response.status(400).json({ error });

    new RegisterUser(this.authRepository, this.tokenSigner)
      .execute(registerUserDto!)
      .then((data) => response.json(data))
      .catch((error) => this.handleError(error, response));
  };

  loginUser = (request: Request, response: Response) => {
    const [error, loginUserDto] = LoginUserDto.create(request.body);

    if (error) return response.status(400).json({ error });

    new LoginUser(this.authRepository, this.tokenSigner)
      .execute(loginUserDto!)
      .then((data) => response.json(data))
      .catch((error) => this.handleError(error, response));
  };

  getUsers = (request: Request, response: Response) => {
    response.json({
      user: (request as { user?: unknown }).user,
    });
  };
}
