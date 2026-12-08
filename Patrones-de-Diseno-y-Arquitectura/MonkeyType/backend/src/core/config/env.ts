import 'dotenv/config';
import { get } from 'env-var';

export const environmentVariables = {
    PORT: get('PORT').required().asIntPositive(),
    MONGO_URL: get('MONGO_URL').required().asString(),
    MONGO_DB_NAME: get('MONGO_DB_NAME').required().asString(),
    JWT_SEED: get('JWT_SEED').required().asString(),
}
