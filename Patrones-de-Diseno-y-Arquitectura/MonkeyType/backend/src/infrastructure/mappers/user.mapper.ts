import { CustomError, UserEntity } from "../../domain";



export class UserMapper {
  static userEntityFromObject(object: { [key: string]: any }) {
    const { id, _id, name, email, password, roles, imageUrl } = object;

    if (!_id && !id) {
      throw CustomError.badRequest('User id is required');
    }

    if (!name) throw CustomError.badRequest('User name is required');
    if (!email) throw CustomError.badRequest('User email is required');
    if (!password) throw CustomError.badRequest('User password is required');
    if (!roles) throw CustomError.badRequest('User roles are required');

    return new UserEntity(
      _id || id,
      name,
      email,
      password,
      roles,
      imageUrl
    );
  }
}